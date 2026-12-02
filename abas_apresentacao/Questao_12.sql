USE grao_da_serra;
SHOW CREATE TRIGGER trg_item_baixa_estoque;
START TRANSACTION;
CALL sp_abrir_pedido(5,1,@novo);
SELECT estoque AS antes FROM produto WHERE id_produto=9;
CALL sp_adicionar_item(@novo,9,1);
SELECT estoque AS depois FROM produto WHERE id_produto=9;
ROLLBACK;
