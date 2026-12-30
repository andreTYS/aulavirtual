-- ============================================================
-- Aula Virtual - IESTP Benjamin Franklin (Moquegua, Peru)
-- Esquema de base de datos - v10 (unidades, silabo y notificaciones por correo)
-- MySQL / MariaDB 10.11+
-- ============================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ------------------------------------------------------------
-- carreras: programas de estudio del instituto
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS carreras (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    duracion_ciclos TINYINT UNSIGNED NOT NULL DEFAULT 6,
    UNIQUE KEY uk_carreras_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- periodos_academicos: ciclos de matricula (ej. "2026-I")
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS periodos_academicos (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,
    activo TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_periodo_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- usuarios: administradores, docentes y estudiantes en una sola
-- tabla, diferenciados por el campo `rol`. Los campos DNI,
-- telefono, carrera_id y apoderado_* solo aplican a estudiantes;
-- especialidad solo aplica a docentes (quedan NULL en los demas
-- casos, simplificacion respecto al PRD para no fragmentar el
-- login/autenticacion en tablas separadas).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS usuarios (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    username VARCHAR(50) NOT NULL,
    email VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    rol ENUM('administrador','docente','estudiante') NOT NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    dni VARCHAR(15) NULL,
    telefono VARCHAR(20) NULL,
    carrera_id INT UNSIGNED NULL,
    especialidad VARCHAR(150) NULL,
    apoderado_nombre VARCHAR(150) NULL,
    apoderado_telefono VARCHAR(20) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_usuarios_username (username),
    UNIQUE KEY uk_usuarios_email (email),
    UNIQUE KEY uk_usuarios_dni (dni),
    KEY idx_usuarios_rol (rol),
    CONSTRAINT fk_usuarios_carrera FOREIGN KEY (carrera_id) REFERENCES carreras(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- cursos: pertenece a una carrera, un ciclo y un periodo
-- academico, con un docente asignado (puede quedar sin asignar).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cursos (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(200) NOT NULL,
    descripcion TEXT NULL,
    carrera_id INT UNSIGNED NOT NULL,
    docente_id INT UNSIGNED NULL,
    ciclo TINYINT UNSIGNED NULL,
    periodo_academico_id INT UNSIGNED NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    silabo_path VARCHAR(500) NULL,
    competencias TEXT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_cursos_carrera FOREIGN KEY (carrera_id) REFERENCES carreras(id) ON DELETE RESTRICT,
    CONSTRAINT fk_cursos_docente FOREIGN KEY (docente_id) REFERENCES usuarios(id) ON DELETE SET NULL,
    CONSTRAINT fk_cursos_periodo FOREIGN KEY (periodo_academico_id) REFERENCES periodos_academicos(id) ON DELETE SET NULL,
    KEY idx_cursos_docente (docente_id),
    KEY idx_cursos_carrera (carrera_id),
    KEY idx_cursos_periodo (periodo_academico_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- unidades: divide un curso en unidades (ej. "Unidad I", "Unidad
-- II"), cada una con su propio peso dentro del promedio final del
-- curso. Las tareas y examenes pertenecen a una unidad; el promedio
-- de cada unidad se calcula primero, y el promedio final del curso
-- es el promedio ponderado de sus unidades.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS unidades (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    curso_id INT UNSIGNED NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    orden SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    peso DECIMAL(5,2) NOT NULL DEFAULT 1.00,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_unidades_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    KEY idx_unidades_curso (curso_id, orden)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- matriculas: relacion muchos-a-muchos entre estudiantes y cursos.
-- `estado` permite dar de baja una matricula dejando registro,
-- en vez de borrarla.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS matriculas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    curso_id INT UNSIGNED NOT NULL,
    estudiante_id INT UNSIGNED NOT NULL,
    fecha_matricula TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado ENUM('activo','retirado') NOT NULL DEFAULT 'activo',
    fecha_baja TIMESTAMP NULL,
    UNIQUE KEY uk_matricula (curso_id, estudiante_id),
    CONSTRAINT fk_matriculas_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    CONSTRAINT fk_matriculas_estudiante FOREIGN KEY (estudiante_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- sesiones: clase programada de un curso (presencial o via Google
-- Meet). El link de Meet solo se muestra activo al estudiante el
-- mismo dia de la sesion (regla de negocio validada en la capa de
-- aplicacion, no en la base de datos). `google_event_id` identifica
-- el evento de Google Calendar creado con la cuenta educativa del
-- docente (via OAuth2), para poder actualizarlo si cambia la fecha;
-- queda NULL si el docente no conecto su cuenta y pego el enlace
-- manualmente.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sesiones (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    curso_id INT UNSIGNED NOT NULL,
    fecha DATE NOT NULL,
    hora_inicio TIME NOT NULL,
    duracion_min SMALLINT UNSIGNED NOT NULL DEFAULT 90,
    tema VARCHAR(200) NOT NULL,
    link_meet VARCHAR(500) NULL,
    google_event_id VARCHAR(255) NULL,
    link_grabacion VARCHAR(500) NULL,
    estado ENUM('programada','realizada','cancelada') NOT NULL DEFAULT 'programada',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_sesiones_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    KEY idx_sesiones_curso_fecha (curso_id, fecha)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- contenidos: material subido por el docente (pdf, video o enlace),
-- ligado al curso y opcionalmente a una sesion especifica.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS contenidos (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    curso_id INT UNSIGNED NOT NULL,
    sesion_id INT UNSIGNED NULL,
    titulo VARCHAR(200) NOT NULL,
    descripcion TEXT NULL,
    tipo ENUM('pdf','video','enlace') NOT NULL,
    archivo_path VARCHAR(500) NULL,
    url VARCHAR(500) NULL,
    fecha_publicacion TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_contenidos_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    CONSTRAINT fk_contenidos_sesion FOREIGN KEY (sesion_id) REFERENCES sesiones(id) ON DELETE SET NULL,
    KEY idx_contenidos_curso (curso_id),
    KEY idx_contenidos_sesion (sesion_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- tareas: asignaciones creadas por el docente, ligadas al curso y
-- opcionalmente a una sesion especifica. `categoria` clasifica la
-- tarea y `peso` es su ponderacion relativa dentro del promedio del
-- curso (una tarea con peso 2 vale el doble que una con peso 1).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tareas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    curso_id INT UNSIGNED NOT NULL,
    sesion_id INT UNSIGNED NULL,
    unidad_id INT UNSIGNED NULL,
    titulo VARCHAR(200) NOT NULL,
    descripcion TEXT NULL,
    categoria ENUM('practica','examen','participacion','trabajo') NOT NULL DEFAULT 'practica',
    peso DECIMAL(5,2) NOT NULL DEFAULT 1.00,
    fecha_limite DATETIME NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tareas_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    CONSTRAINT fk_tareas_sesion FOREIGN KEY (sesion_id) REFERENCES sesiones(id) ON DELETE SET NULL,
    CONSTRAINT fk_tareas_unidad FOREIGN KEY (unidad_id) REFERENCES unidades(id) ON DELETE SET NULL,
    KEY idx_tareas_curso (curso_id),
    KEY idx_tareas_unidad (unidad_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- entregas: archivo subido por el estudiante para una tarea, con
-- calificacion (escala vigesimal peruana 0-20) y comentario del
-- docente. `archivo_path`/`fecha_entrega` quedan NULL cuando el
-- docente califica directamente sin que exista una entrega digital
-- (ej. examen oral o participacion en clase).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS entregas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tarea_id INT UNSIGNED NOT NULL,
    estudiante_id INT UNSIGNED NOT NULL,
    archivo_path VARCHAR(500) NULL,
    fecha_entrega TIMESTAMP NULL,
    calificacion DECIMAL(4,2) NULL,
    comentario TEXT NULL,
    fecha_calificacion TIMESTAMP NULL,
    UNIQUE KEY uk_entrega (tarea_id, estudiante_id),
    CONSTRAINT fk_entregas_tarea FOREIGN KEY (tarea_id) REFERENCES tareas(id) ON DELETE CASCADE,
    CONSTRAINT fk_entregas_estudiante FOREIGN KEY (estudiante_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT chk_calificacion CHECK (calificacion IS NULL OR (calificacion >= 0 AND calificacion <= 20))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- asistencias: registro de asistencia de cada estudiante
-- matriculado en una sesion especifica.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS asistencias (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    sesion_id INT UNSIGNED NOT NULL,
    estudiante_id INT UNSIGNED NOT NULL,
    estado ENUM('presente','tarde','falta','justificado') NOT NULL DEFAULT 'falta',
    observacion TEXT NULL,
    registrado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_asistencia (sesion_id, estudiante_id),
    CONSTRAINT fk_asistencias_sesion FOREIGN KEY (sesion_id) REFERENCES sesiones(id) ON DELETE CASCADE,
    CONSTRAINT fk_asistencias_estudiante FOREIGN KEY (estudiante_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- avisos: muro de anuncios. curso_id NULL = aviso general para
-- todo el instituto (solo administrador); con curso_id = aviso de
-- ese curso, visible para su docente y sus estudiantes matriculados.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS avisos (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    autor_id INT UNSIGNED NULL,
    curso_id INT UNSIGNED NULL,
    titulo VARCHAR(200) NOT NULL,
    contenido TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_avisos_autor FOREIGN KEY (autor_id) REFERENCES usuarios(id) ON DELETE SET NULL,
    CONSTRAINT fk_avisos_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    KEY idx_avisos_curso (curso_id),
    KEY idx_avisos_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- comentarios: foro del curso, visible para el docente y sus
-- estudiantes matriculados. `parent_id` permite un nivel de
-- respuestas anidadas bajo cada publicacion (foro simple, no hilos
-- infinitos).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS comentarios (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    curso_id INT UNSIGNED NOT NULL,
    autor_id INT UNSIGNED NULL,
    parent_id INT UNSIGNED NULL,
    contenido TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_comentarios_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    CONSTRAINT fk_comentarios_autor FOREIGN KEY (autor_id) REFERENCES usuarios(id) ON DELETE SET NULL,
    CONSTRAINT fk_comentarios_parent FOREIGN KEY (parent_id) REFERENCES comentarios(id) ON DELETE CASCADE,
    KEY idx_comentarios_curso (curso_id),
    KEY idx_comentarios_parent (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- conceptos_pago: catalogo de conceptos (matricula, pension, etc.)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS conceptos_pago (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    monto_sugerido DECIMAL(8,2) NULL,
    activo TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_concepto_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- pagos: registro de pagos/vouchers de un estudiante. El estudiante
-- sube su comprobante (queda "pendiente") y el administrador lo
-- valida o rechaza; el administrador tambien puede registrar un
-- pago ya validado directamente (ej. pago en oficina).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pagos (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    estudiante_id INT UNSIGNED NOT NULL,
    concepto_pago_id INT UNSIGNED NOT NULL,
    monto DECIMAL(8,2) NOT NULL,
    fecha_pago DATE NOT NULL,
    numero_voucher VARCHAR(100) NULL,
    comprobante_path VARCHAR(500) NULL,
    estado ENUM('pendiente','validado','rechazado') NOT NULL DEFAULT 'pendiente',
    observacion TEXT NULL,
    registrado_por INT UNSIGNED NULL,
    fecha_validacion TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_pagos_estudiante FOREIGN KEY (estudiante_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_pagos_concepto FOREIGN KEY (concepto_pago_id) REFERENCES conceptos_pago(id) ON DELETE RESTRICT,
    CONSTRAINT fk_pagos_registrador FOREIGN KEY (registrado_por) REFERENCES usuarios(id) ON DELETE SET NULL,
    KEY idx_pagos_estudiante (estudiante_id),
    KEY idx_pagos_estado (estado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- mensajes: mensajeria interna directa entre dos usuarios,
-- opcionalmente asociada a un curso (para dar contexto docente-
-- estudiante). No reemplaza a los avisos (que son de difusion).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mensajes (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    remitente_id INT UNSIGNED NOT NULL,
    destinatario_id INT UNSIGNED NOT NULL,
    curso_id INT UNSIGNED NULL,
    cuerpo TEXT NOT NULL,
    leido TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_mensajes_remitente FOREIGN KEY (remitente_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_mensajes_destinatario FOREIGN KEY (destinatario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    CONSTRAINT fk_mensajes_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE SET NULL,
    KEY idx_mensajes_destinatario (destinatario_id, leido),
    KEY idx_mensajes_remitente (remitente_id),
    KEY idx_mensajes_conversacion (remitente_id, destinatario_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- google_tokens: credenciales OAuth2 de la cuenta educativa de
-- Google de cada docente, usadas para crear/actualizar eventos de
-- Google Calendar con videollamada de Meet en su nombre. El
-- refresh_token no caduca (salvo revocacion manual) y permite
-- renovar el access_token sin pedirle al docente que vuelva a
-- autorizar cada hora.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS google_tokens (
    usuario_id INT UNSIGNED PRIMARY KEY,
    access_token TEXT NOT NULL,
    refresh_token TEXT NOT NULL,
    expira_en TIMESTAMP NOT NULL,
    scope VARCHAR(255) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_google_tokens_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- examenes: prueba de opcion multiple / verdadero-falso, ligada a
-- un curso, con autocalificacion. `peso` funciona igual que en
-- tareas (ponderacion relativa dentro del promedio del curso).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS examenes (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    curso_id INT UNSIGNED NOT NULL,
    unidad_id INT UNSIGNED NULL,
    titulo VARCHAR(200) NOT NULL,
    descripcion TEXT NULL,
    peso DECIMAL(5,2) NOT NULL DEFAULT 1.00,
    fecha_limite DATETIME NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_examenes_curso FOREIGN KEY (curso_id) REFERENCES cursos(id) ON DELETE CASCADE,
    CONSTRAINT fk_examenes_unidad FOREIGN KEY (unidad_id) REFERENCES unidades(id) ON DELETE SET NULL,
    KEY idx_examenes_curso (curso_id),
    KEY idx_examenes_unidad (unidad_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- examen_preguntas: preguntas de opcion multiple o verdadero/falso.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS examen_preguntas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    examen_id INT UNSIGNED NOT NULL,
    enunciado TEXT NOT NULL,
    orden SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT fk_preguntas_examen FOREIGN KEY (examen_id) REFERENCES examenes(id) ON DELETE CASCADE,
    KEY idx_preguntas_examen (examen_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- examen_opciones: alternativas de cada pregunta; `es_correcta`
-- marca la(s) opcion(es) correcta(s) (una sola para verdadero/falso
-- y opcion multiple simple).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS examen_opciones (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    pregunta_id INT UNSIGNED NOT NULL,
    texto VARCHAR(500) NOT NULL,
    es_correcta TINYINT(1) NOT NULL DEFAULT 0,
    orden SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT fk_opciones_pregunta FOREIGN KEY (pregunta_id) REFERENCES examen_preguntas(id) ON DELETE CASCADE,
    KEY idx_opciones_pregunta (pregunta_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- examen_intentos: un unico intento por estudiante y examen, con el
-- puntaje final (escala vigesimal) calculado automaticamente al
-- enviar.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS examen_intentos (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    examen_id INT UNSIGNED NOT NULL,
    estudiante_id INT UNSIGNED NOT NULL,
    puntaje DECIMAL(4,2) NULL,
    fecha_inicio TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_envio TIMESTAMP NULL,
    UNIQUE KEY uk_intento (examen_id, estudiante_id),
    CONSTRAINT fk_intentos_examen FOREIGN KEY (examen_id) REFERENCES examenes(id) ON DELETE CASCADE,
    CONSTRAINT fk_intentos_estudiante FOREIGN KEY (estudiante_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- examen_respuestas: opcion elegida por el estudiante en cada
-- pregunta, dentro de un intento.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS examen_respuestas (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    intento_id INT UNSIGNED NOT NULL,
    pregunta_id INT UNSIGNED NOT NULL,
    opcion_id INT UNSIGNED NULL,
    UNIQUE KEY uk_respuesta (intento_id, pregunta_id),
    CONSTRAINT fk_respuestas_intento FOREIGN KEY (intento_id) REFERENCES examen_intentos(id) ON DELETE CASCADE,
    CONSTRAINT fk_respuestas_pregunta FOREIGN KEY (pregunta_id) REFERENCES examen_preguntas(id) ON DELETE CASCADE,
    CONSTRAINT fk_respuestas_opcion FOREIGN KEY (opcion_id) REFERENCES examen_opciones(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- password_resets: token de un solo uso para restablecer la
-- contrasena por correo. `usado` evita reutilizar un enlace ya
-- aplicado; el token vencido o usado se rechaza en la capa de
-- aplicacion (no hay limpieza automatica por BD, la tabla es
-- pequena y los tokens vencidos no representan un riesgo por si
-- solos).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS password_resets (
    id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT UNSIGNED NOT NULL,
    token_hash CHAR(64) NOT NULL,
    expira_en TIMESTAMP NOT NULL,
    usado TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_password_resets_token (token_hash),
    CONSTRAINT fk_password_resets_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
    KEY idx_password_resets_usuario (usuario_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- Datos iniciales
-- ============================================================

INSERT INTO carreras (nombre, duracion_ciclos) VALUES
    ('Computación e Informática', 6),
    ('Enfermería Técnica', 6),
    ('Contabilidad', 6),
    ('Administración de Empresas', 6),
    ('Electrónica Industrial', 6)
ON DUPLICATE KEY UPDATE nombre = VALUES(nombre);

INSERT INTO conceptos_pago (nombre, monto_sugerido) VALUES
    ('Matrícula', 150.00),
    ('Pensión mensual', 250.00),
    ('Certificado / trámite', 50.00)
ON DUPLICATE KEY UPDATE nombre = VALUES(nombre);

-- Usuario administrador inicial.
-- Usuario: admin  |  Email: admin@iestpbf.edu.pe  |  Contraseña: ver README
-- El hash de abajo corresponde a la contraseña entregada en el README de despliegue.
INSERT INTO usuarios (nombre, apellidos, username, email, password_hash, rol, activo)
VALUES (
    'Administrador',
    'Sistema',
    'admin',
    'admin@iestpbf.edu.pe',
    '$2y$12$MrpBzbyAoZbDEqAKimV2IulleDMNXxE5SPIaRznsXfrFFi3VkTFbG',
    'administrador',
    1
)
ON DUPLICATE KEY UPDATE email = VALUES(email);
