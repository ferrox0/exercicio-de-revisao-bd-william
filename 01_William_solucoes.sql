USE grao_da_serra;

DROP TRIGGER IF EXISTS trg_pedido_bloqueia_alteracao;
DROP TRIGGER IF EXISTS trg_produto_historico_preco;
DROP TRIGGER IF EXISTS trg_item_devolve_estoque;
DROP TRIGGER IF EXISTS trg_item_baixa_estoque;
DROP VIEW IF EXISTS vw_vendas_por_categoria;
DROP VIEW IF EXISTS vw_produtos_para_repor;
DROP VIEW IF EXISTS vw_pedidos_detalhados;
DROP VIEW IF EXISTS vw_cardapio;
DROP PROCEDURE IF EXISTS sp_reajustar_precos_categoria;
DROP PROCEDURE IF EXISTS sp_finalizar_pedido;
DROP PROCEDURE IF EXISTS sp_adicionar_item;
DROP PROCEDURE IF EXISTS sp_abrir_pedido;
DROP FUNCTION IF EXISTS fn_desconto_fidelidade;
DROP FUNCTION IF EXISTS fn_situacao_estoque;
DROP FUNCTION IF EXISTS fn_total_pedido;

DELIMITER $$

-- Questão 1
CREATE FUNCTION fn_total_pedido(p_id_pedido INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10,2);

    SELECT COALESCE(SUM(quantidade * preco_unitario), 0)
      INTO v_total
      FROM item_pedido
     WHERE id_pedido = p_id_pedido;

    RETURN v_total;
END$$

-- Questão 2
CREATE FUNCTION fn_situacao_estoque(p_id_produto INT)
RETURNS VARCHAR(10)
READS SQL DATA
BEGIN
    DECLARE v_estoque INT;
    DECLARE v_minimo INT;

    SELECT estoque, estoque_minimo
      INTO v_estoque, v_minimo
      FROM produto
     WHERE id_produto = p_id_produto;

    IF v_estoque IS NULL OR v_estoque = 0 THEN
        RETURN 'ESGOTADO';
    ELSEIF v_estoque <= v_minimo THEN
        RETURN 'REPOR';
    END IF;

    RETURN 'OK';
END$$

-- Questão 3
CREATE FUNCTION fn_desconto_fidelidade(p_id_cliente INT)
RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
    DECLARE v_qtd_pagos INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_qtd_pagos
      FROM pedido
     WHERE id_cliente = p_id_cliente
       AND status = 'PAGO';

    IF v_qtd_pagos >= 4 THEN
        RETURN 10.00;
    ELSEIF v_qtd_pagos >= 2 THEN
        RETURN 5.00;
    END IF;

    RETURN 0.00;
END$$

-- Questão 4
CREATE PROCEDURE sp_abrir_pedido(
    IN p_id_cliente INT,
    IN p_id_funcionario INT,
    OUT p_id_pedido INT
)
BEGIN
    INSERT INTO pedido (id_cliente, id_funcionario)
    VALUES (p_id_cliente, p_id_funcionario);

    SET p_id_pedido = LAST_INSERT_ID();
END$$

-- Questão 5
CREATE PROCEDURE sp_adicionar_item(
    IN p_id_pedido INT,
    IN p_id_produto INT,
    IN p_quantidade INT
)
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_ativo BOOLEAN;
    DECLARE v_estoque INT;
    DECLARE v_preco DECIMAL(8,2);

    SELECT status INTO v_status
      FROM pedido WHERE id_pedido = p_id_pedido;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido não encontrado.';
    END IF;
    IF v_status <> 'ABERTO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Só é possível adicionar itens a pedidos abertos.';
    END IF;

    SELECT ativo, estoque, preco
      INTO v_ativo, v_estoque, v_preco
      FROM produto WHERE id_produto = p_id_produto;
    IF v_ativo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Produto não encontrado.';
    END IF;
    IF v_ativo = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Produto inativo: não está disponível no cardápio.';
    END IF;
    IF p_quantidade <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A quantidade deve ser maior que zero.';
    END IF;
    IF v_estoque < p_quantidade THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estoque insuficiente para a quantidade solicitada.';
    END IF;

    INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario)
    VALUES (p_id_pedido, p_id_produto, p_quantidade, v_preco);
END$$

-- Questão 6
CREATE PROCEDURE sp_finalizar_pedido(IN p_id_pedido INT)
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_cliente INT;
    DECLARE v_total_bruto DECIMAL(10,2);
    DECLARE v_desconto DECIMAL(4,2);

    SELECT status, id_cliente INTO v_status, v_cliente
      FROM pedido WHERE id_pedido = p_id_pedido;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido não encontrado.';
    END IF;
    IF v_status <> 'ABERTO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Somente pedidos abertos podem ser finalizados.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM item_pedido WHERE id_pedido = p_id_pedido) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Não é possível finalizar um pedido sem itens.';
    END IF;

    SET v_total_bruto = fn_total_pedido(p_id_pedido);
    SET v_desconto = fn_desconto_fidelidade(v_cliente);

    UPDATE pedido
       SET desconto_percentual = v_desconto,
           valor_total = ROUND(v_total_bruto * (1 - v_desconto / 100), 2),
           status = 'PAGO'
     WHERE id_pedido = p_id_pedido;
END$$

-- Questão 7
CREATE PROCEDURE sp_reajustar_precos_categoria(
    IN p_id_categoria INT,
    IN p_percentual DECIMAL(5,2)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM categoria WHERE id_categoria = p_id_categoria) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Categoria não encontrada.';
    END IF;
    IF p_percentual <= -100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'O percentual deve ser maior que -100.';
    END IF;

    UPDATE produto
       SET preco = ROUND(preco * (1 + p_percentual / 100), 2)
     WHERE id_categoria = p_id_categoria;
END$$

-- Questão 12
CREATE TRIGGER trg_item_baixa_estoque
AFTER INSERT ON item_pedido
FOR EACH ROW
BEGIN
    UPDATE produto
       SET estoque = estoque - NEW.quantidade
     WHERE id_produto = NEW.id_produto;
END$$

-- Questão 13
CREATE TRIGGER trg_item_devolve_estoque
AFTER DELETE ON item_pedido
FOR EACH ROW
BEGIN
    UPDATE produto
       SET estoque = estoque + OLD.quantidade
     WHERE id_produto = OLD.id_produto;
END$$

-- Questão 14
CREATE TRIGGER trg_produto_historico_preco
AFTER UPDATE ON produto
FOR EACH ROW
BEGIN
    IF NOT (OLD.preco <=> NEW.preco) THEN
        INSERT INTO historico_preco (id_produto, preco_antigo, preco_novo, usuario)
        VALUES (NEW.id_produto, OLD.preco, NEW.preco, CURRENT_USER());
    END IF;
END$$

-- Questão 15
CREATE TRIGGER trg_pedido_bloqueia_alteracao
BEFORE UPDATE ON pedido
FOR EACH ROW
BEGIN
    IF OLD.status IN ('PAGO', 'CANCELADO') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pedidos pagos ou cancelados não podem ser alterados.';
    END IF;
END$$

DELIMITER ;

-- Questão 8
CREATE VIEW vw_cardapio AS
SELECT p.id_produto,
       c.nome AS categoria,
       p.nome AS produto,
       p.preco,
       fn_situacao_estoque(p.id_produto) AS situacao
  FROM produto p
  JOIN categoria c ON c.id_categoria = p.id_categoria
 WHERE p.ativo = TRUE;

-- Questão 9
CREATE VIEW vw_pedidos_detalhados AS
SELECT p.id_pedido,
       p.data_pedido,
       p.status,
       cl.nome AS cliente,
       f.nome AS atendente,
       COUNT(i.id_produto) AS qtd_itens,
       fn_total_pedido(p.id_pedido) AS valor_bruto,
       p.desconto_percentual,
       p.valor_total
  FROM pedido p
  JOIN cliente cl ON cl.id_cliente = p.id_cliente
  JOIN funcionario f ON f.id_funcionario = p.id_funcionario
  LEFT JOIN item_pedido i ON i.id_pedido = p.id_pedido
 GROUP BY p.id_pedido, p.data_pedido, p.status, cl.nome, f.nome,
          p.desconto_percentual, p.valor_total;

-- Questão 10
CREATE VIEW vw_produtos_para_repor AS
SELECT p.id_produto,
       p.nome AS produto,
       c.nome AS categoria,
       p.estoque,
       p.estoque_minimo,
       p.estoque_minimo - p.estoque AS faltam
  FROM produto p
  JOIN categoria c ON c.id_categoria = p.id_categoria
 WHERE p.ativo = TRUE
   AND p.estoque <= p.estoque_minimo;

-- Questão 11
CREATE VIEW vw_vendas_por_categoria AS
SELECT c.nome AS categoria,
       COALESCE(SUM(CASE WHEN pe.status = 'PAGO' THEN i.quantidade ELSE 0 END), 0) AS unidades,
       COALESCE(SUM(CASE WHEN pe.status = 'PAGO'
                         THEN i.quantidade * i.preco_unitario ELSE 0 END), 0) AS faturamento
  FROM categoria c
  LEFT JOIN produto pr ON pr.id_categoria = c.id_categoria
  LEFT JOIN item_pedido i ON i.id_produto = pr.id_produto
  LEFT JOIN pedido pe ON pe.id_pedido = i.id_pedido
 GROUP BY c.id_categoria, c.nome;
