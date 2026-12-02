USE grao_da_serra;
SHOW CREATE TRIGGER trg_produto_historico_preco;
START TRANSACTION;
CALL sp_reajustar_precos_categoria(1,5);
SELECT id_produto,preco_antigo,preco_novo,usuario FROM historico_preco ORDER BY id_historico;
ROLLBACK;
