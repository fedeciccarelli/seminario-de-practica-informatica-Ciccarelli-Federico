-- Limpieza y base
SET FOREIGN_KEY_CHECKS = 0;

DROP DATABASE IF EXISTS neurorec;
CREATE DATABASE neurorec DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE neurorec;

-- ROLES
CREATE TABLE rol (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  nombre VARCHAR(50) NOT NULL,
  CONSTRAINT uq_rol_nombre UNIQUE (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- USUARIOS
CREATE TABLE usuario (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  username VARCHAR(50) NOT NULL,
  pass_hash VARCHAR(255) NOT NULL,
  estado ENUM('ACTIVO','INACTIVO','BLOQUEADO') NOT NULL DEFAULT 'ACTIVO',
  id_rol BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT uq_usuario_username UNIQUE (username),
  CONSTRAINT fk_usuario_rol
    FOREIGN KEY (id_rol) REFERENCES rol(id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- PACIENTES 
CREATE TABLE paciente (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  nombre VARCHAR(80) NOT NULL,
  apellido VARCHAR(80) NOT NULL,
  fecha_nacimiento DATE NOT NULL,
  diagnostico VARCHAR(255) NULL,
  observaciones TEXT NULL,
  activo TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- RELACIÓN PACIENTE–USUARIO (CUIDADOR/TERAPEUTA)
CREATE TABLE paciente_cuidador (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_paciente BIGINT NOT NULL,
  id_usuario BIGINT NOT NULL,
  rol_relacion ENUM('TUTOR','TERAPEUTA','OTRO') NOT NULL,
  fecha_desde DATE NULL,
  activo TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_pc_paciente
    FOREIGN KEY (id_paciente) REFERENCES paciente(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_pc_usuario
    FOREIGN KEY (id_usuario) REFERENCES usuario(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT uq_pc UNIQUE (id_paciente, id_usuario, rol_relacion),
  KEY fk_pc_paciente_idx (id_paciente),
  KEY fk_pc_usuario_idx (id_usuario)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET FOREIGN_KEY_CHECKS = 1;
ALTER TABLE paciente
  MODIFY activo TINYINT NOT NULL DEFAULT 1;

ALTER TABLE paciente_cuidador
  MODIFY activo TINYINT NOT NULL DEFAULT 1;
  
  USE neurorec;

-- === TERAPIAS ===============================================================
CREATE TABLE terapia (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_paciente  BIGINT NOT NULL,
  id_terapeuta BIGINT NOT NULL,            -- FK a usuario (perfil terapeuta)
  tipo ENUM('FONOAUDIOLOGIA','TO','PSICOLOGIA','PSICOPEDAGOGIA','KINESIOLOGIA','OTRA') NOT NULL,
  objetivo_general VARCHAR(255) NULL,
  ubicacion VARCHAR(120) NULL,
  frecuencia ENUM('SEMANAL','QUINCENAL','MENSUAL','ADHOC') NOT NULL DEFAULT 'SEMANAL',
  dia_semana TINYINT NULL,                 -- 0=Dom, 1=Lun ... 6=Sab (no se valida con CHECK para evitar errores)
  hora TIME NULL,
  estado ENUM('ACTIVA','PAUSADA','FINALIZADA') NOT NULL DEFAULT 'ACTIVA',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_terapia_paciente
    FOREIGN KEY (id_paciente) REFERENCES paciente(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT fk_terapia_terapeuta
    FOREIGN KEY (id_terapeuta) REFERENCES usuario(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

  KEY idx_terapia_paciente (id_paciente),
  KEY idx_terapia_terapeuta (id_terapeuta),
  KEY idx_terapia_estado (estado),
  KEY idx_terapia_frecuencia (frecuencia, dia_semana, hora)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === SESIONES DE TERAPIA ====================================================
CREATE TABLE sesion_terapia (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_terapia BIGINT NOT NULL,
  fecha_hora DATETIME NOT NULL,
  objetivos_trabajados TEXT NULL,
  observaciones TEXT NULL,
  escala_avance TINYINT NULL,              
  adjuntos_url VARCHAR(255) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_sesion_terapia
    FOREIGN KEY (id_terapia) REFERENCES terapia(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  KEY idx_sesion_terapia (id_terapia),
  KEY idx_sesion_fecha (fecha_hora)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

USE neurorec;

-- === OBJETOS DE APEGO =======================================================
CREATE TABLE objeto_apego (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_paciente BIGINT NOT NULL,
  nombre VARCHAR(100) NOT NULL,
  descripcion VARCHAR(255) NULL,
  imagen_url VARCHAR(255) NULL,
  prioridad TINYINT NULL,                
  activo TINYINT NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_objeto_paciente
    FOREIGN KEY (id_paciente) REFERENCES paciente(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT uq_objeto_por_paciente UNIQUE (id_paciente, nombre),
  KEY idx_objeto_paciente (id_paciente),
  KEY idx_objeto_activo (activo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === CRISIS ================================================================
CREATE TABLE crisis (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_paciente BIGINT NOT NULL,
  inicio DATETIME NOT NULL,
  fin DATETIME NULL,
  detonante VARCHAR(120) NULL,            -- si preferís catálogo, luego agregamos tabla y FK
  intensidad ENUM('BAJA','MEDIA','ALTA') NOT NULL,
  conducta TEXT NULL,
  estrategia_aplicada TEXT NULL,
  resultado TEXT NULL,
  notas TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_crisis_paciente
    FOREIGN KEY (id_paciente) REFERENCES paciente(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  KEY idx_crisis_paciente (id_paciente),
  KEY idx_crisis_inicio (inicio),
  KEY idx_crisis_intensidad (intensidad)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === RELACIÓN CRISIS ↔ OBJETOS DE APEGO ====================================
CREATE TABLE crisis_objeto_apego (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_crisis BIGINT NOT NULL,
  id_objeto BIGINT NOT NULL,

  CONSTRAINT fk_coa_crisis
    FOREIGN KEY (id_crisis) REFERENCES crisis(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT fk_coa_objeto
    FOREIGN KEY (id_objeto) REFERENCES objeto_apego(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT uq_crisis_objeto UNIQUE (id_crisis, id_objeto),
  KEY idx_coa_crisis (id_crisis),
  KEY idx_coa_objeto (id_objeto)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
  
USE neurorec;

-- === MEDICACIÓN =============================================================
CREATE TABLE medicacion (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_paciente BIGINT NOT NULL,
  nombre VARCHAR(120) NOT NULL,
  dosis DECIMAL(10,2) NULL,               -- cantidad numérica
  unidad VARCHAR(20) NULL,                -- mg, ml, gotas, etc.
  via ENUM('ORAL','SUBLINGUAL','TOPICA','NASAL','INHALADA','INYECTABLE','OTRA') NOT NULL DEFAULT 'ORAL',
  indicaciones TEXT NULL,                 -- texto libre (antes/después de comidas, etc.)
  medico_indicante VARCHAR(120) NULL,
  activo TINYINT NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_medicacion_paciente
    FOREIGN KEY (id_paciente) REFERENCES paciente(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  KEY idx_med_paciente (id_paciente),
  KEY idx_med_activa (activo),
  KEY idx_med_nombre (nombre)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === RECORDATORIOS DE MEDICACIÓN ===========================================
CREATE TABLE recordatorio_medicacion (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_medicacion BIGINT NOT NULL,
  hora TIME NULL,                         -- hora fija diaria (opcional)
  recurrencia VARCHAR(200) NULL,          -- RRULE iCal (ej: FREQ=DAILY;INTERVAL=1)
  fecha_desde DATE NULL,
  fecha_hasta DATE NULL,
  id_responsable BIGINT NULL,             -- FK a usuario que recibe la alerta
  activo TINYINT NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_rec_med
    FOREIGN KEY (id_medicacion) REFERENCES medicacion(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT fk_rec_responsable
    FOREIGN KEY (id_responsable) REFERENCES usuario(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

  KEY idx_rec_med (id_medicacion),
  KEY idx_rec_responsable (id_responsable),
  KEY idx_rec_activo (activo),
  KEY idx_rec_fechas (fecha_desde, fecha_hasta)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === TOMAS (LOG DE CUMPLIMIENTO) ===========================================
CREATE TABLE toma_medicacion (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_recordatorio BIGINT NOT NULL,
  fecha_hora_programada DATETIME NOT NULL,
  fecha_hora_real DATETIME NULL,          -- se completa cuando se registra la toma
  estado ENUM('PENDIENTE','TOMADA','OMITIDA') NOT NULL DEFAULT 'PENDIENTE',
  observaciones TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_toma_recordatorio
    FOREIGN KEY (id_recordatorio) REFERENCES recordatorio_medicacion(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  KEY idx_toma_recordatorio (id_recordatorio),
  KEY idx_toma_programada (fecha_hora_programada),
  KEY idx_toma_estado (estado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

USE neurorec;

-- === PICTOGRAMAS ============================================================
CREATE TABLE pictograma (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  categoria VARCHAR(80) NULL,
  etiqueta VARCHAR(120) NOT NULL,
  recurso_url VARCHAR(255) NULL,
  activo TINYINT NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_pic_activo (activo),
  KEY idx_pic_categoria (categoria),
  KEY idx_pic_etiqueta (etiqueta)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === ACTIVIDADES (agenda de niño) ===========================================
CREATE TABLE actividad (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_paciente BIGINT NOT NULL,
  tipo ENUM('RUTINA','JUEGO','TAREA','OTRA') NOT NULL,
  titulo VARCHAR(140) NOT NULL,
  descripcion TEXT NULL,
  fecha_inicio DATETIME NULL,
  fecha_fin DATETIME NULL,
  recurrencia VARCHAR(200) NULL,           -- RRULE iCal opcional
  prioridad ENUM('BAJA','MEDIA','ALTA') NULL,
  estado ENUM('PROGRAMADA','EN_PROCESO','COMPLETADA','CANCELADA') NOT NULL DEFAULT 'PROGRAMADA',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_actividad_paciente
    FOREIGN KEY (id_paciente) REFERENCES paciente(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  KEY idx_act_paciente (id_paciente),
  KEY idx_act_fechas (fecha_inicio, fecha_fin),
  KEY idx_act_estado (estado),
  KEY idx_act_tipo (tipo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === RELACIÓN ACTIVIDAD ↔ PICTOGRAMA =======================================
CREATE TABLE actividad_pictograma (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_actividad BIGINT NOT NULL,
  id_pictograma BIGINT NOT NULL,
  orden INT NULL,

  CONSTRAINT fk_ap_actividad
    FOREIGN KEY (id_actividad) REFERENCES actividad(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT fk_ap_pictograma
    FOREIGN KEY (id_pictograma) REFERENCES pictograma(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

  CONSTRAINT uq_act_pic UNIQUE (id_actividad, id_pictograma),
  KEY idx_ap_actividad (id_actividad),
  KEY idx_ap_pictograma (id_pictograma)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === RUTINAS ================================================================
CREATE TABLE rutina (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_paciente BIGINT NOT NULL,
  nombre VARCHAR(140) NOT NULL,
  descripcion TEXT NULL,
  recurrencia VARCHAR(200) NULL,           -- RRULE (ej: FREQ=DAILY;INTERVAL=1)
  activo TINYINT NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NULL ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT fk_rutina_paciente
    FOREIGN KEY (id_paciente) REFERENCES paciente(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT uq_rutina_nombre_paciente UNIQUE (id_paciente, nombre),
  KEY idx_rutina_paciente (id_paciente),
  KEY idx_rutina_activo (activo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === PASOS DE RUTINA ========================================================
CREATE TABLE rutina_paso (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_rutina BIGINT NOT NULL,
  orden INT NOT NULL,                       -- 1..N
  descripcion VARCHAR(255) NOT NULL,
  id_pictograma BIGINT NULL,                -- opcional
  duracion_estimada_min INT NULL,           -- duración estimada

  CONSTRAINT fk_rp_rutina
    FOREIGN KEY (id_rutina) REFERENCES rutina(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  CONSTRAINT fk_rp_pictograma
    FOREIGN KEY (id_pictograma) REFERENCES pictograma(id)
    ON DELETE SET NULL ON UPDATE CASCADE,

  CONSTRAINT uq_rutina_orden UNIQUE (id_rutina, orden),
  KEY idx_rp_rutina (id_rutina),
  KEY idx_rp_pictograma (id_pictograma)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

USE neurorec;

-- === NOTIFICACIONES =========================================================
CREATE TABLE notificacion (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_usuario BIGINT NOT NULL,                        -- destinatario
  canal ENUM('APP','EMAIL','SMS') NOT NULL DEFAULT 'APP',
  mensaje VARCHAR(255) NOT NULL,
  fecha_programada DATETIME NOT NULL,
  fecha_enviada DATETIME NULL,
  estado ENUM('PENDIENTE','ENVIADA','FALLIDA') NOT NULL DEFAULT 'PENDIENTE',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT fk_notif_usuario
    FOREIGN KEY (id_usuario) REFERENCES usuario(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  KEY idx_notif_usuario (id_usuario),
  KEY idx_notif_estado (estado),
  KEY idx_notif_fecha (fecha_programada)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === AUDITORÍA (log de operaciones) ========================================
CREATE TABLE auditoria (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  id_usuario BIGINT NULL,                             -- actor
  tabla VARCHAR(100) NOT NULL,
  operacion ENUM('INSERT','UPDATE','DELETE','LOGIN') NOT NULL,
  ip VARCHAR(45) NULL,

  CONSTRAINT fk_auditoria_usuario
    FOREIGN KEY (id_usuario) REFERENCES usuario(id)
    ON DELETE SET NULL ON UPDATE CASCADE,

  KEY idx_aud_tabla (tabla),
  KEY idx_aud_operacion (operacion),
  KEY idx_aud_fecha (fecha)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- === DETALLE DE AUDITORÍA ===================================================
CREATE TABLE auditoria_detalle (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  id_auditoria BIGINT NOT NULL,
  campo VARCHAR(100) NOT NULL,
  valor_anterior TEXT NULL,
  valor_nuevo TEXT NULL,

  CONSTRAINT fk_aud_det_aud
    FOREIGN KEY (id_auditoria) REFERENCES auditoria(id)
    ON DELETE CASCADE ON UPDATE CASCADE,

  KEY idx_aud_det_aud (id_auditoria),
  KEY idx_aud_det_campo (campo)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

USE neurorec;

-- Insertar un rol y un usuario
INSERT INTO rol (nombre) VALUES ('TEST');
INSERT INTO usuario (username, pass_hash, estado, id_rol)
VALUES ('usuario.test', '1234', 'ACTIVO', (SELECT id FROM rol WHERE nombre='TEST'));

-- Insertar un paciente
INSERT INTO paciente (nombre, apellido, fecha_nacimiento, diagnostico, activo)
VALUES ('Juan', 'Pérez', '2010-05-10', 'TEA nivel 1', 1);

-- Vincular paciente con usuario
INSERT INTO paciente_cuidador (id_paciente, id_usuario, rol_relacion, fecha_desde, activo)
VALUES (LAST_INSERT_ID(), (SELECT id FROM usuario WHERE username='usuario.test'), 'TUTOR', CURRENT_DATE(), 1);


-- Ver los pacientes con su cuidador
SELECT p.nombre AS Paciente, p.apellido, u.username AS Cuidador, pc.rol_relacion
FROM paciente p
JOIN paciente_cuidador pc ON pc.id_paciente = p.id
JOIN usuario u ON u.id = pc.id_usuario;

-- Eliminar la relacion
DELETE FROM paciente_cuidador WHERE id_usuario = (SELECT id FROM usuario WHERE username='usuario.test');

-- eliminar paciente y usuario
DELETE FROM paciente WHERE nombre='Juan' AND apellido='Pérez';
DELETE FROM usuario WHERE username='usuario.test';
DELETE FROM rol WHERE nombre='TEST';
