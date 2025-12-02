-- CALL pa_tcr_cambio_estado('987654321001',NULL,0,36);
CREATE PROCEDURE pa_tcr_cambio_estado(
    IN i_cuenta VARCHAR(20),
    IN i_tarjeta VARCHAR(20),
    IN i_tipo_ent TINYINT,
    IN i_nuevo_estado INT
)
BEGIN
    -- Variables de control
    DECLARE v_existe_cuenta_tarjeta INT DEFAULT 0;
    DECLARE v_estado_actual_id INT DEFAULT NULL;
    DECLARE v_categoria_actual TINYINT DEFAULT NULL;
    DECLARE v_categoria_nuevo TINYINT DEFAULT NULL;
    DECLARE v_desc_actual VARCHAR(255) DEFAULT NULL;
    DECLARE v_desc_nuevo VARCHAR(255) DEFAULT NULL;
    DECLARE v_es_temporal_desbloqueable BOOLEAN DEFAULT FALSE;
    DECLARE v_tarjeta_verificar VARCHAR(20) DEFAULT NULL;
    DECLARE v_cuenta_verificar VARCHAR(20) DEFAULT NULL;

    -- Variables de salida
    DECLARE v_status VARCHAR(30) DEFAULT 'ERROR';
    DECLARE v_mensaje TEXT DEFAULT 'Error desconocido';
    DECLARE v_nuevo_id_tx BIGINT DEFAULT NULL;

    -- Handler para errores SQL
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET v_status = 'ERROR_SQL';
        SET v_mensaje = 'Error en la base de datos durante la operación';
    END;

    -- Iniciar transacción
    START TRANSACTION;

    -- ===============================================
    -- VALIDACIÓN 1: Parámetros de entrada
    -- ===============================================
    IF i_tipo_ent IS NULL OR i_tipo_ent NOT IN (0, 1) THEN
        SET v_status = 'ERROR_PARAMETROS';
        SET v_mensaje = 'Tipo de entidad debe ser 0 (CUENTA) o 1 (TARJETA)';
        ROLLBACK;
    END IF;

    IF i_nuevo_estado IS NULL OR i_nuevo_estado <= 0 THEN
        SET v_status = 'ERROR_PARAMETROS';
        SET v_mensaje = 'ID del nuevo estado es requerido y debe ser válido';
        ROLLBACK;
    END IF;

    IF (i_tipo_ent = 0 AND (i_cuenta IS NULL OR TRIM(i_cuenta) = '')) OR
       (i_tipo_ent = 1 AND (i_tarjeta IS NULL OR TRIM(i_tarjeta) = '')) THEN
        SET v_status = 'ERROR_PARAMETROS';
        SET v_mensaje = CASE WHEN i_tipo_ent = 0 THEN 'Número de cuenta requerido' ELSE 'Número de tarjeta requerido' END;
        ROLLBACK;
    END IF;

    -- Normalizar entradas
    SET i_cuenta = TRIM(COALESCE(i_cuenta, ''));
    SET i_tarjeta = TRIM(COALESCE(i_tarjeta, ''));

    -- ===============================================
    -- VALIDACIÓN 2: Verificar que el nuevo estado existe
    -- ===============================================
    SELECT
        eb_estado,
        eb_descripcion_estado
    INTO
        v_categoria_nuevo,
        v_desc_nuevo
    FROM emi_h_estado_ctatarj_bb
    WHERE eb_id_estado = i_nuevo_estado
      AND eb_tipo_producto = i_tipo_ent
      AND eb_estado_registro = 0
    LIMIT 1;

    IF v_categoria_nuevo IS NULL THEN
        SET v_status = 'ERROR_ESTADO_INEXISTENTE';
        SET v_mensaje = CONCAT('Estado ID ', i_nuevo_estado, ' no existe para tipo ',
                              CASE WHEN i_tipo_ent = 0 THEN 'CUENTA' ELSE 'TARJETA' END);
        ROLLBACK;
    END IF;

    -- ===============================================
    -- VALIDACIÓN 3: Verificar cuenta/tarjeta válida
    -- ===============================================
    IF i_tipo_ent = 0 THEN
        -- Validar cuenta
        SELECT COUNT(*), MIN(mp_pan)
        INTO v_existe_cuenta_tarjeta, v_tarjeta_verificar
        FROM emi_t_medio_pago_tarjeta
        WHERE mp_cuenta = i_cuenta;

        SET v_cuenta_verificar = i_cuenta;
    ELSE
        -- Validar tarjeta
        SELECT COUNT(*), MIN(mp_cuenta)
        INTO v_existe_cuenta_tarjeta, v_cuenta_verificar
        FROM emi_t_medio_pago_tarjeta
        WHERE mp_pan = i_tarjeta;

        SET v_tarjeta_verificar = i_tarjeta;
    END IF;

    IF v_existe_cuenta_tarjeta = 0 THEN
        SET v_status = 'ERROR_NO_ENCONTRADO';
        SET v_mensaje = CASE WHEN i_tipo_ent = 0
                           THEN CONCAT('Cuenta ', i_cuenta, ' no encontrada en el sistema')
                           ELSE CONCAT('Tarjeta no encontrada en el sistema') END;
        ROLLBACK;
    END IF;

    -- Para cuentas, usar la primera tarjeta asociada para el historial
    IF i_tipo_ent = 0 THEN
        SET i_tarjeta = v_tarjeta_verificar;
    ELSE
        SET i_cuenta = v_cuenta_verificar;
    END IF;

    -- ===============================================
    -- VALIDACIÓN 4: Obtener estado actual
    -- ===============================================
    SELECT
        h.he_est_act,
        bb.eb_estado,
        bb.eb_descripcion_estado
    INTO
        v_estado_actual_id,
        v_categoria_actual,
        v_desc_actual
    FROM emi_t_hist_esta_cta_tarj h
    INNER JOIN emi_h_estado_ctatarj_bb bb ON bb.eb_id_estado = h.he_est_act
    WHERE h.he_cta_tarj = CASE WHEN i_tipo_ent = 0 THEN i_cuenta ELSE i_cuenta END
      AND h.he_tarj = i_tarjeta
      AND h.he_tip_ent = i_tipo_ent
      AND h.he_ult_est = 1
      AND h.he_est_reg = 1
      AND bb.eb_tipo_producto = i_tipo_ent
      AND bb.eb_estado_registro = 0
    ORDER BY h.he_fec_camb DESC, h.he_id_tx DESC
    LIMIT 1;

    -- ===============================================
    -- VALIDACIÓN 5: No cambiar al mismo estado
    -- ===============================================
    IF v_estado_actual_id = i_nuevo_estado THEN
        SET v_status = 'ERROR_MISMO_ESTADO';
        SET v_mensaje = CONCAT('La ', CASE WHEN i_tipo_ent = 0 THEN 'cuenta' ELSE 'tarjeta' END,
                              ' ya se encuentra en el estado: ', v_desc_nuevo);
        ROLLBACK;
    END IF;

    -- ===============================================
    -- VALIDACIÓN 6: Reglas de transición de estados
    -- ===============================================

    -- Si estado actual es cancelatorio (1), no permitir activación ni bloqueo
    IF v_categoria_actual = 1 AND v_categoria_nuevo IN (0, 2) THEN
        SET v_status = 'ERROR_DESDE_CANCELATORIO';
        SET v_mensaje = CONCAT('No se puede cambiar desde un estado cancelatorio (', v_desc_actual,
                              ') a un estado ',
                              CASE WHEN v_categoria_nuevo = 0 THEN 'normal' ELSE 'de bloqueo' END);
        ROLLBACK;
    END IF;

    -- Si es desbloqueo (desde bloqueo a normal), validar que sea desbloqueable
    IF v_categoria_actual = 2 AND v_categoria_nuevo = 0 THEN
        -- Determinar si el bloqueo actual es temporal/desbloqueable
        SET v_es_temporal_desbloqueable = (
            v_desc_actual LIKE '%temporal%' OR
            v_desc_actual LIKE '%Temporal%' OR
            v_desc_actual LIKE '%cliente%' OR
            v_desc_actual LIKE '%Cliente%' OR
            v_desc_actual LIKE '%preventiv%' OR
            v_desc_actual LIKE '%Preventiv%' OR
            v_desc_actual LIKE '%ejecutivo%' OR
            v_desc_actual LIKE '%Ejecutivo%' OR
            v_desc_actual LIKE '%entrega%' OR
            v_desc_actual LIKE '%Entrega%' OR
            v_desc_actual LIKE '%falta%' OR
            v_desc_actual LIKE '%Falta%'
        );

        IF NOT v_es_temporal_desbloqueable THEN
            SET v_status = 'ERROR_BLOQUEO_PERMANENTE';
            SET v_mensaje = CONCAT('No se puede desbloquear el estado: ', v_desc_actual,
                                  '. Solo se permiten desbloqueos de estados temporales o desbloqueables');
            ROLLBACK;
        END IF;
    END IF;

    -- ===============================================
    -- EJECUCIÓN: Marcar estados anteriores como no actuales
    -- ===============================================
    UPDATE emi_t_hist_esta_cta_tarj
    SET he_ult_est = 0,
        he_usr_mod = 'pa_tcr_cambio_estado',
        he_fec_mod = NOW()
    WHERE he_cta_tarj = i_cuenta
      AND he_tarj = i_tarjeta
      AND he_tip_ent = i_tipo_ent
      AND he_ult_est = 1
      AND he_est_reg = 1;

    -- ===============================================
    -- EJECUCIÓN: Insertar nuevo registro de estado
    -- ===============================================
    INSERT INTO emi_t_hist_esta_cta_tarj (
        he_tip_ent,
        he_tarj,
        he_cta_tarj,
        he_est_act,
        he_fec_camb,
        he_usr_ing,
        he_fec_ing,
        he_est_reg,
        he_ult_est
    ) VALUES (
        i_tipo_ent,
        i_tarjeta,
        i_cuenta,
        i_nuevo_estado,
        NOW(),
        'pa_tcr_cambio_estado',
        NOW(),
        1,
        1
    );

    SET v_nuevo_id_tx = LAST_INSERT_ID();

    -- ===============================================
    -- FINALIZACIÓN EXITOSA
    -- ===============================================
    COMMIT;

    SET v_status = 'SUCCESS';
    SET v_mensaje = CONCAT('Cambio de estado exitoso. ',
                          CASE WHEN i_tipo_ent = 0 THEN 'Cuenta ' ELSE 'Tarjeta ' END,
                          CASE WHEN i_tipo_ent = 0 THEN i_cuenta ELSE '****' END,
                          ' cambió de "', COALESCE(v_desc_actual, 'Sin estado previo'),
                          '" a "', v_desc_nuevo, '"');

    -- ===============================================
    -- RESPUESTA
    -- ===============================================
    SELECT
        v_status as status,
        v_mensaje as mensaje,
        v_nuevo_id_tx as id_transaccion_generada,
        i_cuenta as cuenta_procesada,
        CASE WHEN i_tipo_ent = 1 THEN 'TARJETA_OCULTA' ELSE NULL END as tarjeta_procesada,
        CASE WHEN i_tipo_ent = 0 THEN 'CUENTA' ELSE 'TARJETA' END as tipo_entidad,
        COALESCE(v_desc_actual, 'Sin estado previo') as estado_anterior,
        v_desc_nuevo as estado_nuevo,
        NOW() as fecha_procesamiento;

END;