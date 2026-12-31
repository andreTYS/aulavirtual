<?php
declare(strict_types=1);
require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/includes/auth.php';
require_once __DIR__ . '/includes/functions.php';

if (isLoggedIn()) {
    redirect(dashboardUrlForRole($_SESSION['user_rol']));
}

$token = trim((string) ($_GET['token'] ?? $_POST['token'] ?? ''));
$error = null;
$exito = false;
$reset = null;

if ($token === '') {
    $error = 'Enlace inválido.';
} else {
    $tokenHash = hash('sha256', $token);
    $stmt = $pdo->prepare(
        'SELECT pr.id, pr.usuario_id, pr.expira_en, pr.usado, u.nombre, u.apellidos
         FROM password_resets pr JOIN usuarios u ON u.id = pr.usuario_id
         WHERE pr.token_hash = :hash LIMIT 1'
    );
    $stmt->execute(['hash' => $tokenHash]);
    $reset = $stmt->fetch();

    if (!$reset || (int) $reset['usado'] === 1 || strtotime($reset['expira_en']) < time()) {
        $error = 'Este enlace ya no es válido. Puede haber expirado o ya haber sido usado. Solicita uno nuevo.';
        $reset = null;
    }
}

if ($reset && $_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf();

    $password = (string) ($_POST['password'] ?? '');
    $password2 = (string) ($_POST['password2'] ?? '');

    if (strlen($password) < 8) {
        $error = 'La contraseña debe tener al menos 8 caracteres.';
    } elseif ($password !== $password2) {
        $error = 'Las contraseñas no coinciden.';
    } else {
        $pdo->beginTransaction();
        $upd = $pdo->prepare('UPDATE usuarios SET password_hash = :hash WHERE id = :id');
        $upd->execute(['hash' => password_hash($password, PASSWORD_BCRYPT), 'id' => $reset['usuario_id']]);

        // Invalida este token y cualquier otro enlace de recuperacion
        // pendiente del mismo usuario (ej. si pidio el correo varias veces).
        $inv = $pdo->prepare('UPDATE password_resets SET usado = 1 WHERE usuario_id = :id AND usado = 0');
        $inv->execute(['id' => $reset['usuario_id']]);
        $pdo->commit();

        $exito = true;
        $reset = null;
    }
}

$pageTitle = 'Restablecer contraseña - ' . APP_NAME;
require __DIR__ . '/includes/header.php';
?>
<div class="av-login">
    <div class="av-login__panel">
        <div class="av-login__panel-logo"><img src="/assets/img/logo.png" alt="IESTPBF"></div>
        <h2>Aula Virtual <span>IESTP Benjamín Franklin</span></h2>
        <p>Plataforma de gestión académica para matrícula, contenidos, tareas y calificaciones del instituto.</p>
    </div>
    <div class="av-login__form">
        <div class="av-login__box">
            <h1>Restablecer contraseña</h1>

            <?php if ($exito): ?>
                <div class="av-alert av-alert--success"><span>Tu contraseña se actualizó correctamente.</span></div>
                <p class="av-login__sub"><a href="/login.php">Ir a iniciar sesión</a></p>
            <?php elseif (!$reset): ?>
                <div class="av-alert av-alert--danger"><span><?= e($error ?? 'Enlace inválido.') ?></span></div>
                <p class="av-login__sub"><a href="/solicitar_password.php">Solicitar un nuevo enlace</a></p>
            <?php else: ?>
                <p class="av-login__sub">Hola <?= e($reset['nombre']) ?>, elige tu nueva contraseña.</p>

                <?php if ($error): ?>
                    <div class="av-alert av-alert--danger"><span><?= e($error) ?></span></div>
                <?php endif; ?>

                <form method="post" novalidate>
                    <?= csrfField() ?>
                    <input type="hidden" name="token" value="<?= e($token) ?>">
                    <div class="av-fg">
                        <label>Nueva contraseña</label>
                        <input type="password" name="password" required minlength="8" autofocus>
                    </div>
                    <div class="av-fg">
                        <label>Repetir contraseña</label>
                        <input type="password" name="password2" required minlength="8">
                    </div>
                    <button type="submit" class="av-btn av-btn--primary av-btn--block">Guardar nueva contraseña</button>
                </form>
            <?php endif; ?>
        </div>
    </div>
</div>
<?php require __DIR__ . '/includes/footer.php'; ?>
