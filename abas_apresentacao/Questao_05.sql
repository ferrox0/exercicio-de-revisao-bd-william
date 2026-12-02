USE grao_da_serra;
SHOW CREATE PROCEDURE sp_adicionar_item;
START TRANSACTION;
CALL sp_abrir_pedido(5,1,@novo);
CALL sp_adicionar_item(@novo,2,2);
SELECT * FROM item_pedido WHERE id_pedido=@novo;
ROLLBACK;
