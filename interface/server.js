require('dotenv').config();
const express = require('express');
const db = require('./db');
const app = express();
app.use(express.json());
app.use(express.static('public'));

const get = (path, fn) => app.get(path, async (req, res) => { try { res.json(await fn(req)); } catch (e) { res.status(400).json({ erro: e.sqlMessage || e.message }); } });
const post = (path, fn) => app.post(path, async (req, res) => { try { res.json(await fn(req.body)); } catch (e) { res.status(400).json({ erro: e.sqlMessage || e.message }); } });
get('/api/cardapio', () => db.listarCardapio()); get('/api/clientes', () => db.listarClientes()); get('/api/funcionarios', () => db.listarFuncionarios()); get('/api/categorias', () => db.listarCategorias());
get('/api/pedidos', r => db.listarPedidos(r.query.status)); get('/api/reposicao', () => db.listarProdutosParaRepor()); get('/api/vendas', () => db.listarVendasPorCategoria()); get('/api/historico', () => db.listarHistoricoPrecos()); get('/api/pedidos/:id/itens', r => db.itensDoPedido(r.params.id));
post('/api/pedidos', b => db.abrirPedido(b.idCliente, b.idFuncionario)); post('/api/itens', async b => { await db.adicionarItem(b.idPedido, b.idProduto, b.quantidade); return { ok: true }; }); post('/api/itens/remover', async b => { await db.removerItem(b.idPedido, b.idProduto); return { ok: true }; }); post('/api/pedidos/finalizar', b => db.finalizarPedido(b.idPedido)); post('/api/reajuste', async b => { await db.reajustarPrecos(b.idCategoria, b.percentual); return { ok: true }; });
app.listen(process.env.PORT || 3000, () => console.log('Abra http://localhost:3000'));
