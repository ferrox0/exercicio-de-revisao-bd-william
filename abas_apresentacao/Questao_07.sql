USE grao_da_serra;
SHOW CREATE PROCEDURE sp_reajustar_precos_categoria;
START TRANSACTION;
CALL sp_reajustar_precos_categoria(1,10);
SELECT id_produto,nome,preco FROM produto WHERE id_categoria=1;
ROLLBACK;
