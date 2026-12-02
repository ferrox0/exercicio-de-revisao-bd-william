USE grao_da_serra;
SHOW CREATE TRIGGER trg_item_devolve_estoque;
START TRANSACTION;
CALL sp_abrir_pedido(5,1,@novo);
CALL sp_adicionar_item(@novo,9,1);
SELECT estoque AS antes_de_excluir FROM produto WHERE id_produto=9;
DELETE FROM item_pedido WHERE id_pedido=@novo AND id_produto=9;
SELECT estoque AS depois_de_excluir FROM produto WHERE id_produto=9;
ROLLBACK;
