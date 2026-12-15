<?php
require_once __DIR__ . '/../app/conexao.php';

$erro = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $titulo = trim($_POST['titulo'] ?? '');
    $descricao = trim($_POST['descricao'] ?? '');

    if ($titulo === '') {
        $erro = 'Informe o título da tarefa.';
    } else {
        $sql = "INSERT INTO tarefas (titulo, descricao) VALUES (?, ?)";
        $stmt = $conexao->prepare($sql);
        $stmt->bind_param("ss", $titulo, $descricao);

        if ($stmt->execute()) {
            header("Location: index.php?mensagem=" . urlencode("Tarefa cadastrada com sucesso!"));
            exit;
        }
        $erro = 'Não foi possível cadastrar a tarefa.';
    }
}
?>
<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Nova tarefa</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>
<div class="container formulario-container">
    <a href="index.php" class="voltar">← Voltar para tarefas</a>
    <h1>Adicionar tarefa</h1>
    <p class="subtitulo">Preencha as informações abaixo.</p>
    <?php if ($erro): ?><p class="erro"><?= htmlspecialchars($erro) ?></p><?php endif; ?>
    <form method="POST" action="adicionar.php">
        <label for="titulo">Título</label>
        <input id="titulo" type="text" name="titulo" maxlength="150" required value="<?= htmlspecialchars($_POST['titulo'] ?? '') ?>">
        <label for="descricao">Descrição</label>
        <textarea id="descricao" name="descricao" rows="5"><?= htmlspecialchars($_POST['descricao'] ?? '') ?></textarea>
        <button type="submit" class="botao">Cadastrar tarefa</button>
    </form>
</div>
</body>
</html>
