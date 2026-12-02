USE grao_da_serra;
SHOW CREATE PROCEDURE sp_finalizar_pedido;
START TRANSACTION;
CALL sp_finalizar_pedido(10);
SELECT id_pedido,status,desconto_percentual,valor_total FROM pedido WHERE id_pedido=10;
ROLLBACK;
