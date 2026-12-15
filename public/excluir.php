<?php
require_once __DIR__ . '/../app/conexao.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header("Location: index.php");
    exit;
}

$id = filter_input(INPUT_POST, 'id', FILTER_VALIDATE_INT);
if (!$id) {
    header("Location: index.php?mensagem=" . urlencode("Tarefa inválida."));
    exit;
}

$sql = "DELETE FROM tarefas WHERE id = ?";
$stmt = $conexao->prepare($sql);
$stmt->bind_param("i", $id);

if ($stmt->execute()) {
    header("Location: index.php?mensagem=" . urlencode("Tarefa excluída com sucesso!"));
    exit;
}

die("Erro ao excluir tarefa.");
?>
