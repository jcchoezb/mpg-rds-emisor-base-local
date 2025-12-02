/**********************************************************************
******/
/* Archivo:                   pa_mpg_c_busca_gestion.sp            */
/* Motor de Base:             MYSQL                                 */
/* Base de datos:             DB_TC_ODS_EMI                         */
/* Aplicacion:                Migración CREDIMATIC                 */
/* Servidor:                  AWS                                   */
/* Stored procedure:          pa_mpg_c_busca_gestion               */
/* Procesamiento:             BATCH                                */
/* Ult.ControlTarea:          GPR-5610                             */
/* Disenado por:              Iroute (Angel Zambrano)              */
/* Fecha de escritura:        29/Ago/2025                          */
/* Ult.Referencia:            REF 1                                */
/**********************************************************************
******/
/* IMPORTANTE                                                       */
/* "Este programa es parte de los paquetes bancarios propiedad de  */
/* BANCO BOLIVARIANO S.A.                                          */
/* Su uso no autorizado queda expresamente prohibido asi como      */
/* cualquier alteracion o agregado hecho por alguno de sus         */
/* usuarios sin el debido consentimiento por escrito de la         */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante." */
/**********************************************************************
******/
/* PROPOSITO: Consulta de gestiones con filtros múltiples y        */
/* paginación, incluyendo información adicional del cliente y      */
/* retornando múltiples resultsets                                 */
/**********************************************************************
******/
/* MODIFICACIONES:                                                  */
/**********************************************************************
******/
/* REF FECHA      AUTOR              RATIONAL                      */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                     */
/*     Correción de nomenclatura, manejo de errores y estructura  */
/*     según estándares bancarios                                  */
/**********************************************************************
******/

USE db_tc_ods_emi;

DROP PROCEDURE IF EXISTS `pa_mpg_c_busca_gestion`;
DROP PROCEDURE IF EXISTS `db_tc_ods_emi`.`pa_mpg_c_busca_gestion`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_busca_gestion`(
    IN e_ge_cuenta VARCHAR(12),
    IN e_ge_tarjeta VARCHAR(22),
    IN e_ge_tipogestion INT,
    IN e_fecha_desde VARCHAR(10),
    IN e_fecha_hasta VARCHAR(10),
    IN e_page INT,
    IN e_page_size INT
)
BEGIN
    DECLARE v_offset INT DEFAULT 0;
    DECLARE v_clave_generada VARCHAR(50) DEFAULT '';
    DECLARE v_total_registros INT DEFAULT 0;
    DECLARE v_cuenta_busqueda VARCHAR(12) DEFAULT '';
    DECLARE v_tarjeta_busqueda VARCHAR(22) DEFAULT '';
    DECLARE v_fecha_desde_valid DATE DEFAULT NULL;
    DECLARE v_fecha_hasta_valid DATE DEFAULT NULL;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        SELECT 
            'ERROR' AS s_status,
            'Error inesperado en la ejecución del procedimiento' AS s_mensaje,
            v_error_msg AS s_detalle_error;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Validar y establecer valores por defecto para parámetros
    SET e_page = IFNULL(e_page, 1);
    SET e_page_size = IFNULL(e_page_size, 10);
    
    -- Validar página y tamaño de página
    IF e_page < 1 THEN
        SET e_page = 1;
    END IF;
    
    IF e_page_size < 1 OR e_page_size > 1000 THEN
        SET e_page_size = 10;
    END IF;
    
    -- Calcular offset para paginación
    SET v_offset = (e_page - 1) * e_page_size;
    
    -- Limpiar y preparar variables de búsqueda
    SET v_cuenta_busqueda = TRIM(IFNULL(e_ge_cuenta, ''));
    SET v_tarjeta_busqueda = TRIM(IFNULL(e_ge_tarjeta, ''));
    
    -- Validar y convertir fechas
    IF e_fecha_desde IS NOT NULL AND TRIM(e_fecha_desde) != '' THEN
        SET v_fecha_desde_valid = STR_TO_DATE(e_fecha_desde, '%Y-%m-%d');
    END IF;
    
    IF e_fecha_hasta IS NOT NULL AND TRIM(e_fecha_hasta) != '' THEN
        SET v_fecha_hasta_valid = STR_TO_DATE(e_fecha_hasta, '%Y-%m-%d');
    END IF;
    
    -- Generar clave única si se proporciona tarjeta
    IF v_tarjeta_busqueda != '' THEN
        SET v_clave_generada = LEFT(v_tarjeta_busqueda, 6);
        SET v_clave_generada = CONCAT(v_clave_generada, RIGHT('000000000', 7 - COALESCE(LENGTH(v_cuenta_busqueda), 0)));
        SET v_clave_generada = CONCAT(v_clave_generada, COALESCE(v_cuenta_busqueda, ''));
        SET v_clave_generada = CONCAT(v_clave_generada, RIGHT('000', 3 - LENGTH(RIGHT(LEFT(v_tarjeta_busqueda, 11), 3))));
        SET v_clave_generada = CONCAT(v_clave_generada, RIGHT(LEFT(v_tarjeta_busqueda, 11), 3));
        SET v_clave_generada = CONCAT(v_clave_generada, RIGHT(v_tarjeta_busqueda, 4));
    END IF;
    
    -- =====================================================
    -- PRIMER RESULTSET: DATOS DE LAS GESTIONES PAGINADAS
    -- =====================================================
    SELECT
        ge.ge_id,
        DATE_FORMAT(ge.ge_fenaci, '%Y-%m-%d') AS s_ge_fenaci,
        ge.ge_tipogestion,
        ge.ge_descripcion,
        ge.ge_ejecutivo,
        ge.ge_tarjeta,
        ge.ge_clave_unica,
        ge.ge_cuenta,
        IFNULL(ge.ge_monto, 0.0) AS s_ge_monto,
        cat.s_descripcion_banco AS s_tipo_gestion_desc
    FROM adq_t_gestiones_bb ge
    LEFT JOIN adq_tc_m_catalogos cat 
        ON cat.s_nom_catalogo = 'TipoGestion'
        AND cat.s_codigo_banco = ge.ge_tipogestion
    WHERE 1=1
        -- Filtro por cuenta
        AND (
            v_cuenta_busqueda = ''
            OR TRIM(IFNULL(ge.ge_cuenta, '')) = v_cuenta_busqueda
        )
        -- Filtro por tarjeta usando clave generada
        AND (
            v_tarjeta_busqueda = ''
            OR (
                v_clave_generada != ''
                AND TRIM(IFNULL(ge.ge_clave_unica, '')) = v_clave_generada
            )
            OR (
                TRIM(IFNULL(ge.ge_tarjeta, '')) LIKE CONCAT('%', RIGHT(v_tarjeta_busqueda, 4), '%')
            )
        )
        -- Filtro por tipo de gestión
        AND (
            e_ge_tipogestion IS NULL
            OR ge.ge_tipogestion = e_ge_tipogestion
        )
        -- Filtro por fecha desde
        AND (
            v_fecha_desde_valid IS NULL
            OR ge.ge_fenaci >= v_fecha_desde_valid
        )
        -- Filtro por fecha hasta
        AND (
            v_fecha_hasta_valid IS NULL
            OR ge.ge_fenaci <= v_fecha_hasta_valid
        )
    ORDER BY ge.ge_fenaci DESC, ge.ge_id DESC
    LIMIT e_page_size OFFSET v_offset;
    
    -- =====================================================
    -- SEGUNDO RESULTSET: TOTAL DE REGISTROS PARA PAGINACIÓN
    -- =====================================================
    SELECT COUNT(*) AS s_total_registros
    FROM adq_t_gestiones_bb ge
    WHERE 1=1
        AND (
            v_cuenta_busqueda = ''
            OR TRIM(IFNULL(ge.ge_cuenta, '')) = v_cuenta_busqueda
        )
        AND (
            v_tarjeta_busqueda = ''
            OR (
                v_clave_generada != ''
                AND TRIM(IFNULL(ge.ge_clave_unica, '')) = v_clave_generada
            )
            OR (
                TRIM(IFNULL(ge.ge_tarjeta, '')) LIKE CONCAT('%', RIGHT(v_tarjeta_busqueda, 4), '%')
            )
        )
        AND (
            e_ge_tipogestion IS NULL
            OR ge.ge_tipogestion = e_ge_tipogestion
        )
        AND (
            v_fecha_desde_valid IS NULL
            OR ge.ge_fenaci >= v_fecha_desde_valid
        )
        AND (
            v_fecha_hasta_valid IS NULL
            OR ge.ge_fenaci <= v_fecha_hasta_valid
        );
    
    -- =====================================================
    -- TERCER RESULTSET: INFORMACIÓN ADICIONAL DEL CLIENTE
    -- =====================================================
    SELECT
        IFNULL(mp.mp_calpart, '') AS s_mp_calpart,
        IFNULL(mp.mp_nombenred, '') AS s_mp_nombenred,
        IFNULL(mp.mp_cuenta, '') AS s_mp_cuenta,
        'SUCCESS' AS s_status,
        'Consulta ejecutada correctamente' AS s_mensaje
    FROM emi_t_medio_pago_tarjeta mp
    WHERE 1=1
        AND (
            (v_cuenta_busqueda != '' AND TRIM(IFNULL(mp.mp_cuenta, '')) = v_cuenta_busqueda)
            OR
            (v_tarjeta_busqueda != '' AND TRIM(IFNULL(mp.mp_pan, '')) = v_tarjeta_busqueda)
        )
    LIMIT 1;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_c_busca_gestion` TO `admin`@`%`;