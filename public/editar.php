<?php
require_once __DIR__ . '/../app/conexao.php';

$id = filter_input(INPUT_GET, 'id', FILTER_VALIDATE_INT);
if (!$id) {
    header("Location: index.php?mensagem=" . urlencode("Tarefa inválida."));
    exit;
}

$sql = "SELECT * FROM tarefas WHERE id = ?";
$stmt = $conexao->prepare($sql);
$stmt->bind_param("i", $id);
$stmt->execute();
$tarefa = $stmt->get_result()->fetch_assoc();

if (!$tarefa) {
    header("Location: index.php?mensagem=" . urlencode("Tarefa não encontrada."));
    exit;
}
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Editar tarefa</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>
<div class="container formulario-container">
    <a href="index.php" class="voltar">← Voltar para tarefas</a>
    <h1>Editar tarefa</h1>
    <p class="subtitulo">Altere os dados e salve as mudanças.</p>
    <form action="atualizar.php" method="POST">
        <input type="hidden" name="id" value="<?= (int)$tarefa['id'] ?>">
        <label for="titulo">Título</label>
        <input id="titulo" type="text" name="titulo" maxlength="150" required value="<?= htmlspecialchars($tarefa['titulo']) ?>">
        <label for="descricao">Descrição</label>
        <textarea id="descricao" name="descricao" rows="5"><?= htmlspecialchars($tarefa['descricao'] ?? '') ?></textarea>
        <label for="status">Status</label>
        <select id="status" name="status">
            <option value="Pendente" <?= $tarefa['status'] === 'Pendente' ? 'selected' : '' ?>>Pendente</option>
            <option value="Concluída" <?= $tarefa['status'] === 'Concluída' ? 'selected' : '' ?>>Concluída</option>
        </select>
        <button type="submit" class="botao">Salvar alterações</button>
    </form>
</div>
</body>
</html>
