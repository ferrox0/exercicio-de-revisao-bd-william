USE grao_da_serra;
SHOW CREATE FUNCTION fn_total_pedido;
SELECT fn_total_pedido(1) AS pedido_1, fn_total_pedido(3) AS pedido_3, fn_total_pedido(99) AS inexistente;
