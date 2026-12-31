<?php
declare(strict_types=1);
require_once __DIR__ . '/config/database.php';
require_once __DIR__ . '/includes/auth.php';
require_once __DIR__ . '/includes/functions.php';
require_once __DIR__ . '/includes/mailer.php';

if (isLoggedIn()) {
    redirect(dashboardUrlForRole($_SESSION['user_rol']));
}

$enviado = false;
$error = null;

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    requireValidCsrf();

    $identifier = trim((string) ($_POST['identifier'] ?? ''));

    if ($identifier === '') {
        $error = 'Ingrese su usuario o correo institucional.';
    } elseif (!smtpIsConfigured()) {
        $error = 'El envío de correos no está configurado todavía. Pide al administrador que restablezca tu contraseña manualmente.';
    } else {
        $stmt = $pdo->prepare(
            'SELECT id, nombre, apellidos, email FROM usuarios
             WHERE (username = :i1 OR email = :i2) AND activo = 1 LIMIT 1'
        );
        $stmt->execute(['i1' => $identifier, 'i2' => $identifier]);
        $user = $stmt->fetch();

        // Respuesta identica exista o no el usuario: no revela si un
        // correo/usuario esta registrado en el sistema.
        if ($user) {
            $token = bin2hex(random_bytes(32));
            $tokenHash = hash('sha256', $token);

            $ins = $pdo->prepare(
                'INSERT INTO password_resets (usuario_id, token_hash, expira_en) VALUES (:uid, :hash, DATE_ADD(NOW(), INTERVAL 1 HOUR))'
            );
            $ins->execute(['uid' => $user['id'], 'hash' => $tokenHash]);

            $resetUrl = (isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off' ? 'https://' : 'http://')
                . $_SERVER['HTTP_HOST'] . '/restablecer_password.php?token=' . $token;

            notificarRecuperacionPassword($user['email'], $user['nombre'] . ' ' . $user['apellidos'], $resetUrl);
        }

        $enviado = true;
    }
}

$pageTitle = 'Recuperar contraseña - ' . APP_NAME;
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
            <h1>Recuperar contraseña</h1>

            <?php if ($enviado): ?>
                <div class="av-alert av-alert--success"><span>Si el usuario o correo existe en el sistema, te enviamos un enlace para restablecer tu contraseña. Revisa tu bandeja de entrada (y spam).</span></div>
                <p class="av-login__sub"><a href="/login.php">Volver a iniciar sesión</a></p>
            <?php else: ?>
                <p class="av-login__sub">Ingresa tu usuario o correo institucional y te enviaremos un enlace para restablecerla.</p>

                <?php if ($error): ?>
                    <div class="av-alert av-alert--danger"><span><?= e($error) ?></span></div>
                <?php endif; ?>

                <form method="post" novalidate>
                    <?= csrfField() ?>
                    <div class="av-fg">
                        <label>Usuario o correo</label>
                        <input type="text" name="identifier" required autofocus value="<?= e($_POST['identifier'] ?? '') ?>">
                    </div>
                    <button type="submit" class="av-btn av-btn--primary av-btn--block">Enviar enlace</button>
                </form>
                <p class="av-login__sub" style="margin-top:14px"><a href="/login.php">Volver a iniciar sesión</a></p>
            <?php endif; ?>
        </div>
    </div>
</div>
<?php require __DIR__ . '/includes/footer.php'; ?>
