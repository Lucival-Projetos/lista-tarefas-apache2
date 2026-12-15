<?php
require_once __DIR__ . '/../app/conexao.php';

$sql = "SELECT * FROM tarefas ORDER BY id DESC";
$resultado = $conexao->query($sql);
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Minha Lista de Tarefas</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>
<div class="container">
    <header>
        <div>
            <p class="eyebrow">ORGANIZAÇÃO PESSOAL</p>
            <h1>Minha Lista de Tarefas</h1>
            <p class="subtitulo">Organize suas atividades em um só lugar.</p>
        </div>
        <a href="adicionar.php" class="botao">+ Nova tarefa</a>
    </header>

    <?php if (isset($_GET['mensagem'])): ?>
        <p class="mensagem"><?= htmlspecialchars($_GET['mensagem']) ?></p>
    <?php endif; ?>

    <?php if ($resultado && $resultado->num_rows > 0): ?>
        <div class="tabela-wrapper">
        <table>
            <thead>
                <tr>
                    <th>#</th>
                    <th>Tarefa</th>
                    <th>Descrição</th>
                    <th>Status</th>
                    <th>Ações</th>
                </tr>
            </thead>
            <tbody>
            <?php while ($tarefa = $resultado->fetch_assoc()): ?>
                <tr>
                    <td><?= (int)$tarefa['id'] ?></td>
                    <td class="titulo-tarefa"><?= htmlspecialchars($tarefa['titulo']) ?></td>
                    <td><?= htmlspecialchars($tarefa['descricao'] ?? '') ?></td>
                    <td>
                        <span class="status <?= $tarefa['status'] === 'Concluída' ? 'concluida' : 'pendente' ?>">
                            <?= htmlspecialchars($tarefa['status']) ?>
                        </span>
                    </td>
                    <td class="acoes">
                        <a href="editar.php?id=<?= (int)$tarefa['id'] ?>">Editar</a>
                        <form action="excluir.php" method="POST" onsubmit="return confirm('Deseja realmente excluir esta tarefa?');">
                            <input type="hidden" name="id" value="<?= (int)$tarefa['id'] ?>">
                            <button type="submit" class="link-excluir">Excluir</button>
                        </form>
                    </td>
                </tr>
            <?php endwhile; ?>
            </tbody>
        </table>
        </div>
    <?php else: ?>
        <div class="vazio">
            <h2>Nenhuma tarefa cadastrada</h2>
            <p>Adicione sua primeira tarefa para começar.</p>
            <a href="adicionar.php" class="botao">Adicionar tarefa</a>
        </div>
    <?php endif; ?>
</div>
</body>
</html>
