CREATE PROCEDURE pa_tcr_est_act_cta(
    IN i_cta VARCHAR(20)
)
BEGIN
    DECLARE v_estado_id INT DEFAULT NULL;
    DECLARE v_fecha_cambio DATETIME DEFAULT NULL;


    DECLARE v_codigo_estado VARCHAR(10) DEFAULT NULL;
    DECLARE v_descripcion VARCHAR(255) DEFAULT NULL;
    DECLARE v_fecha_modificacion DATETIME DEFAULT NULL;
    DECLARE v_status VARCHAR(20) DEFAULT 'NOT_FOUND';


    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        SET v_status = 'ERROR';
    END;

    IF i_cta IS NULL OR TRIM(i_cta) = '' THEN
        SELECT
            'N/A' as codigo_estado,
            'Número de cuenta requerido' as descripcion,
            NULL as fecha_modificacion,
            'INVALID_INPUT' as status,
            COALESCE(i_cta, 'NULL') as cuenta_consultada;
    END IF;


    SELECT
        h.he_est_act,
        h.he_fec_camb
    INTO
        v_estado_id,
        v_fecha_cambio
    FROM emi_t_hist_esta_cta_tarj h
    WHERE h.he_cta_tarj = TRIM(i_cta)
      AND h.he_tip_ent = 0  -- 0 para cuentas
      AND h.he_ult_est = 1  -- Estado actual
      AND h.he_est_reg = 1  -- Registro activo
    ORDER BY h.he_fec_camb DESC, h.he_id_tx DESC
    LIMIT 1;


    IF v_estado_id IS NOT NULL THEN
        SELECT
            CASE
                WHEN bb.eb_uso_codigo = 0 THEN bb.eb_cod_estado_bb
                WHEN bb.eb_uso_codigo = 1 THEN bb.eb_cod_estado_hist
                ELSE bb.eb_cod_estado_bb
            END as codigo_estado,
            bb.eb_descripcion_estado
        INTO
            v_codigo_estado,
            v_descripcion
        FROM emi_h_estado_ctatarj_bb bb
        WHERE bb.eb_id_estado = v_estado_id
          AND bb.eb_tipo_producto = 0  -- Cuentas
          AND bb.eb_estado_registro = 0;  -- Registro activo

        SET v_fecha_modificacion = v_fecha_cambio;
        SET v_status = 'SUCCESS';
    END IF;
    SELECT
        COALESCE(v_codigo_estado, 'N/A') as codigo_estado,
        COALESCE(v_descripcion, 'Estado no encontrado') as descripcion,
        v_fecha_modificacion as fecha_modificacion,
        v_status as status,
        TRIM(i_cta) as cuenta_consultada;
END;


-- CALL pa_tcr_est_act_cta('887766554433');