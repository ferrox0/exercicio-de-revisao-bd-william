USE grao_da_serra;
SHOW CREATE PROCEDURE sp_abrir_pedido;
START TRANSACTION;
CALL sp_abrir_pedido(5,1,@novo);
SELECT @novo AS numero_pedido;
SELECT id_pedido,status FROM pedido WHERE id_pedido=@novo;
ROLLBACK;
