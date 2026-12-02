const mysql = require('mysql2/promise');

const pool = mysql.createPool({
  host: process.env.DB_HOST,
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME || 'grao_da_serra',
  allowPublicKeyRetrieval: true,
  waitForConnections: true,
  connectionLimit: 5
});

const query = async (sql, params = []) => (await pool.execute(sql, params))[0];

async function listarCardapio() { return query('SELECT * FROM vw_cardapio ORDER BY categoria, produto'); }
async function listarClientes() { return query('SELECT id_cliente, nome FROM cliente ORDER BY nome'); }
async function listarFuncionarios() { return query('SELECT id_funcionario, nome, cargo FROM funcionario ORDER BY nome'); }
async function abrirPedido(idCliente, idFuncionario) {
  const conn = await pool.getConnection();
  try { await conn.query('CALL sp_abrir_pedido(?, ?, @pedido)', [idCliente, idFuncionario]);
    const [[row]] = await conn.query('SELECT @pedido AS id_pedido'); return row; }
  finally { conn.release(); }
}
async function adicionarItem(idPedido, idProduto, quantidade) {
  await query('CALL sp_adicionar_item(?, ?, ?)', [idPedido, idProduto, quantidade]);
}
async function removerItem(idPedido, idProduto) {
  await query('DELETE FROM item_pedido WHERE id_pedido = ? AND id_produto = ?', [idPedido, idProduto]);
}
async function finalizarPedido(idPedido) { await query('CALL sp_finalizar_pedido(?)', [idPedido]); return query('SELECT * FROM vw_pedidos_detalhados WHERE id_pedido = ?', [idPedido]); }
async function listarPedidos(status) {
  return status ? query('SELECT * FROM vw_pedidos_detalhados WHERE status = ? ORDER BY data_pedido DESC', [status]) : query('SELECT * FROM vw_pedidos_detalhados ORDER BY data_pedido DESC');
}
async function listarProdutosParaRepor() { return query('SELECT * FROM vw_produtos_para_repor ORDER BY categoria, produto'); }
async function listarVendasPorCategoria() { return query('SELECT * FROM vw_vendas_por_categoria ORDER BY categoria'); }
async function reajustarPrecos(idCategoria, percentual) { await query('CALL sp_reajustar_precos_categoria(?, ?)', [idCategoria, percentual]); }
async function listarHistoricoPrecos() { return query('SELECT h.*, p.nome AS produto FROM historico_preco h JOIN produto p ON p.id_produto=h.id_produto ORDER BY data_alteracao DESC'); }
async function listarCategorias() { return query('SELECT id_categoria, nome FROM categoria ORDER BY nome'); }
async function itensDoPedido(idPedido) { return query('SELECT i.*, p.nome AS produto FROM item_pedido i JOIN produto p ON p.id_produto=i.id_produto WHERE i.id_pedido=?', [idPedido]); }

module.exports = { listarCardapio, listarClientes, listarFuncionarios, abrirPedido, adicionarItem, removerItem, finalizarPedido, listarPedidos, listarProdutosParaRepor, listarVendasPorCategoria, reajustarPrecos, listarHistoricoPrecos, listarCategorias, itensDoPedido };
