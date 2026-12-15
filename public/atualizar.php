<?php
require_once __DIR__ . '/../app/conexao.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header("Location: index.php");
    exit;
}

$id = filter_input(INPUT_POST, 'id', FILTER_VALIDATE_INT);
$titulo = trim($_POST['titulo'] ?? '');
$descricao = trim($_POST['descricao'] ?? '');
$status = $_POST['status'] ?? 'Pendente';

if (!$id || $titulo === '' || !in_array($status, ['Pendente', 'Concluída'], true)) {
    header("Location: index.php?mensagem=" . urlencode("Dados inválidos."));
    exit;
}

$sql = "UPDATE tarefas SET titulo = ?, descricao = ?, status = ? WHERE id = ?";
$stmt = $conexao->prepare($sql);
$stmt->bind_param("sssi", $titulo, $descricao, $status, $id);

if ($stmt->execute()) {
    header("Location: index.php?mensagem=" . urlencode("Tarefa atualizada com sucesso!"));
    exit;
}

die("Erro ao atualizar tarefa.");
?>
