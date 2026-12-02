USE grao_da_serra;
SHOW CREATE TRIGGER trg_pedido_bloqueia_alteracao;
UPDATE pedido SET valor_total=1 WHERE id_pedido=1;
