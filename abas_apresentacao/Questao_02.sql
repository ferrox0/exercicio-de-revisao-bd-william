USE grao_da_serra;
SHOW CREATE FUNCTION fn_situacao_estoque;
SELECT nome, estoque, estoque_minimo, fn_situacao_estoque(id_produto) AS situacao FROM produto ORDER BY id_produto;
