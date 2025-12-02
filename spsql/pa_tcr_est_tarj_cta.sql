CREATE PROCEDURE pa_tcr_est_tarj_cta(
    IN i_cta VARCHAR(20)
)
BEGIN
    -- Variables para parámetros de enmascaramiento
    DECLARE v_char_mask VARCHAR(1) DEFAULT 'X';
    DECLARE v_num_mask INT DEFAULT 6;
    DECLARE v_num_bin INT DEFAULT 8;
    DECLARE v_status VARCHAR(20) DEFAULT 'SUCCESS';
    
    -- Handler para errores SQL
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        SET v_status = 'ERROR';
    END;
    
    -- Validar parámetro de entrada
    IF i_cta IS NULL OR TRIM(i_cta) = '' THEN
        SELECT 
            'ENTRADA_INVALIDA' as status,
            'Número de cuenta requerido' as mensaje,
            COALESCE(i_cta, 'NULL') as cuenta_consultada,
            0 as total_tarjetas;
        LEAVE;
    END IF;
    
    -- Obtener parámetros de enmascaramiento
    SELECT pa_valor INTO v_char_mask 
    FROM adq_tc_m_parametros 
    WHERE pa_nombre = 'CHARMASK' 
    LIMIT 1;
    
    SELECT CAST(pa_valor AS UNSIGNED) INTO v_num_mask 
    FROM adq_tc_m_parametros 
    WHERE pa_nombre = 'NUMMASK' 
    LIMIT 1;
    
    SELECT CAST(pa_valor AS UNSIGNED) INTO v_num_bin 
    FROM adq_tc_m_parametros 
    WHERE pa_nombre = 'NUMBIN' 
    LIMIT 1;
    
    -- Consulta principal: obtener tarjetas asociadas a la cuenta con sus estados
    SELECT 
        -- Información de la tarjeta enmascarada
        fn_enmascarar(1, v_char_mask, v_num_bin, v_num_mask, mp.mp_pan) as tarjeta_ofuscada,
        
        -- Estados actuales de la procesadora
        mp.mp_codblq as codigo_bloqueo,
        mp.mp_indsittar as indsittar,
        
        -- Estado actual del banco (desde historial)
        bb_actual.eb_cod_estado_bb as estado_actual_banco,
        bb_actual.eb_cod_estado_hist as estado_anterior_10dig,
        bb_actual.eb_descripcion_estado as descripcion_estado,
        
        -- Información de procesadora (si existe mapeo)
        ep.ep_cod_procesadora as estado_procesadora,
        
        -- Fechas
        hist.he_fec_camb as fecha_cambio_estado,
        mp.mp_fecultblq as fecha_ultimo_bloqueo,
        
        -- Información adicional
        mp.mp_cuenta as cuenta_asociada,
        mp.mp_pan as pan_original,  -- Para debug, remover en producción
        hist.he_ult_est as es_estado_actual,
        
        -- Status de la consulta
        v_status as query_status
        
    FROM emi_t_medio_pago_tarjeta mp
    
    -- Join con historial de estados (buscar estado actual)
    LEFT JOIN emi_t_hist_esta_cta_tarj hist ON (
        hist.he_tarj = mp.mp_pan
        AND hist.he_tip_ent = 1  -- 1 para tarjetas
        AND hist.he_ult_est = 1  -- Estado actual
        AND hist.he_est_reg = 1  -- Registro activo
    )
    
    -- Join con tabla de estados del banco
    LEFT JOIN emi_h_estado_ctatarj_bb bb_actual ON (
        bb_actual.eb_id_estado = hist.he_est_act
        AND bb_actual.eb_tipo_producto = 1  -- Tarjetas
        AND bb_actual.eb_estado_registro = 0  -- Registro activo
    )
    
    -- Join con estados de procesadora (si existe mapeo)
    LEFT JOIN emi_h_estado_procesadora ep ON (
        ep.ep_cod_estado_bb = hist.he_est_act
        AND ep.tipo_producto = 1  -- Tarjetas
        AND ep.ep_estado_registro = 0  -- Registro activo
    )
    
    WHERE mp.mp_cuenta = TRIM(i_cta)
      AND mp.mp_fecbaja = '1900-01-01'  -- Tarjetas activas (sin fecha de baja)
    
    ORDER BY 
        mp.mp_fecalta DESC,  -- Más recientes primero
        mp.mp_pan;