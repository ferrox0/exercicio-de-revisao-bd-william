USE grao_da_serra;
SHOW CREATE FUNCTION fn_desconto_fidelidade;
SELECT nome, fn_desconto_fidelidade(id_cliente) AS desconto FROM cliente;
