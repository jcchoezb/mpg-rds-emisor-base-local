/**********************************************************************/
/* Archivo:                   pa_mpg_ccategoria_cuenta.sql            */
/* Motor de Base:             MYSQL                                   */
/* Base de datos:             DB_TC_ODS_EMI                           */
/* Aplicacion:                Migración CREDIMATIC                    */
/* Servidor:                  AWS                                     */
/* Stored procedure:          pa_mpg_ccategoria_cuenta                */
/* Procesamiento:             BATCH                                   */
/* Ult.ControlTarea:          GPR-5610                                */
/* Disenado por:              Iroute (Angel Zambrano)                 */
/* Fecha de escritura:        29/Ago/2025                             */
/* Ult.Referencia:            REF 1                                   */
/**********************************************************************/
/* IMPORTANTE                                                         */
/* "Este programa es parte de los paquetes bancarios propiedad de     */
/* BANCO BOLIVARIANO S.A.                                             */
/* Su uso no autorizado queda expresamente prohibido asi como         */
/* cualquier alteracion o agregado hecho por alguno de sus            */
/* usuarios sin el debido consentimiento por escrito de la            */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."    */
/**********************************************************************/
/* PROPOSITO: Consulta información detallada de una cuenta            */
/* incluyendo datos de la tarjeta, cliente, categoria y estados       */
/* con enmascaramiento de datos sensibles                             */
/**********************************************************************/
/* MODIFICACIONES:                                                    */
/**********************************************************************/
/* REF FECHA      AUTOR              RATIONAL                         */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                       */
/*     Correción de nomenclatura, manejo de errores, reemplazo        */
/*     de subconsultas por JOINs según estándares bancarios           */
/**********************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_ccategoria_cuenta`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_ccategoria_cuenta`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_ccategoria_cuenta`(
    IN e_cuenta VARCHAR(12)
)
BEGIN
    DECLARE v_codigo_error INT DEFAULT 0;
    DECLARE v_mensaje_error VARCHAR(255) DEFAULT '';
    DECLARE v_char_mask CHAR(1) DEFAULT 'X';
    DECLARE v_tarjeta_ofuscada VARCHAR(22) DEFAULT '';
    DECLARE v_num_bin INT DEFAULT 8;
    DECLARE v_num_mask INT DEFAULT 6;
    DECLARE v_now_date DATE;
    DECLARE v_cuenta_existe INT DEFAULT 0;
    DECLARE v_cuenta_activa INT DEFAULT 0;
    DECLARE v_tarjeta_titular_existe INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';

    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        SET v_codigo_error = -1;
        SET v_mensaje_error = 'Error inesperado en la ejecución del procedimiento';
        SELECT 
            v_codigo_error AS s_codigo_error, 
            v_mensaje_error AS s_mensaje_error,
            v_error_msg AS s_detalle_error;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;

    SET v_now_date = CURDATE();
    
    -- Validar parámetro de entrada
    IF e_cuenta IS NULL OR TRIM(e_cuenta) = '' THEN
        SET v_codigo_error = 4;
        SET v_mensaje_error = 'Número de cuenta requerido';
        SELECT 
            v_codigo_error AS s_codigo_error,
            v_mensaje_error AS s_mensaje_error,
            COALESCE(e_cuenta, 'NULL') AS s_cuenta_consultada,
            0 AS s_total_registros;
        LEAVE;
    END IF;

    -- Validar si existe la cuenta
    SELECT COUNT(1)
    INTO v_cuenta_existe
    FROM emi_t_cuenta_medio_pago 
    WHERE cu_cuenta = TRIM(e_cuenta);
    
    IF v_cuenta_existe = 0 THEN
        SET v_codigo_error = 1;
        SET v_mensaje_error = 'Cuenta de la tarjeta no existe';
        SELECT 
            v_codigo_error AS s_codigo_error, 
            v_mensaje_error AS s_mensaje_error,
            TRIM(e_cuenta) AS s_cuenta_consultada;
        LEAVE;
    END IF;

    -- Validar si la cuenta está activa
    SELECT COUNT(1)
    INTO v_cuenta_activa
    FROM emi_t_cuenta_medio_pago 
    WHERE cu_cuenta = TRIM(e_cuenta) 
      AND (cu_fecbaja IS NULL OR cu_fecbaja > v_now_date);
    
    IF v_cuenta_activa = 0 THEN
        SET v_codigo_error = 2;
        SET v_mensaje_error = 'Cuenta de la tarjeta inactiva';
        SELECT 
            v_codigo_error AS s_codigo_error, 
            v_mensaje_error AS s_mensaje_error,
            TRIM(e_cuenta) AS s_cuenta_consultada;
        LEAVE;
    END IF;

    -- Validar que exista una tarjeta titular asociada
    SELECT COUNT(1)
    INTO v_tarjeta_titular_existe
    FROM emi_t_medio_pago_tarjeta 
    WHERE mp_cuenta = TRIM(e_cuenta) 
      AND mp_calpart = 'TI';
    
    IF v_tarjeta_titular_existe = 0 THEN
        SET v_codigo_error = 3;
        SET v_mensaje_error = 'No existe tarjeta titular asociada a la cuenta';
        SELECT 
            v_codigo_error AS s_codigo_error, 
            v_mensaje_error AS s_mensaje_error,
            TRIM(e_cuenta) AS s_cuenta_consultada;
        LEAVE;
    END IF;

    -- Cargar parámetros de enmascaramiento usando JOINs
    SELECT 
        COALESCE(p1.pa_valor, 'X') AS char_mask,
        COALESCE(CAST(p2.pa_valor AS UNSIGNED), 6) AS num_mask,
        COALESCE(CAST(p3.pa_valor AS UNSIGNED), 8) AS num_bin
    INTO 
        v_char_mask,
        v_num_mask,
        v_num_bin
    FROM (SELECT 1 as dummy_id) d
    LEFT JOIN adq_tc_m_parametros p1 ON p1.pa_nombre = 'CHARMASK'
    LEFT JOIN adq_tc_m_parametros p2 ON p2.pa_nombre = 'NUMMASK'
    LEFT JOIN adq_tc_m_parametros p3 ON p3.pa_nombre = 'NUMBIN'
    LIMIT 1;

    -- Obtener PAN enmascarado de la tarjeta titular
    SELECT fn_enmascarar(1, v_char_mask, v_num_mask, v_num_bin, mp_pan)
    INTO v_tarjeta_ofuscada
    FROM emi_t_medio_pago_tarjeta
    WHERE mp_cuenta = TRIM(e_cuenta) 
      AND mp_calpart = 'TI'
    LIMIT 1;

    SET v_codigo_error = 0;
    SET v_mensaje_error = 'TRANSACCION EXITOSA';

    -- Consulta principal con JOINs optimizados
    SELECT
        v_codigo_error AS s_codigo_error,
        v_mensaje_error AS s_mensaje_error,
        cu.cu_cuenta AS s_cuenta,
        v_tarjeta_ofuscada AS s_tarjeta,
        COALESCE(mp.mp_nombenred, 'SIN NOMBRE') AS s_nombre_plastico_1,
        COALESCE(mp.mp_nombreemp, 'SIN NOMBRE') AS s_nombre_plastico_2,
        COALESCE(p1.p1_identcli, '') AS s_identcli,
        COALESCE(p1.p1_numdoc, '') AS s_numero_identificacion,
        COALESCE(cu.cu_codcat, '') AS s_categoria,
        IF(mp.mp_calpart = 'TI', 'Titular', 'Beneficiario') AS s_participacion,
        COALESCE(cb.s_descripcion_banco, 'NO DEFINIDO') AS s_estado_cuenta,
        DATE_FORMAT(mp.mp_fecalta,'%Y/%m/%d %H:%i:%s') AS s_fecha_apertura,
        DATE_FORMAT(mp.mp_feccadtar,'%Y/%m/%d %H:%i:%s') AS s_fecha_expiracion,
        COALESCE(cua.cua_tipcamcat, '') AS s_tipo_cambio_categoria,
        LPAD(COALESCE(mp.mp_codmar, 0), 2, '0') AS s_cod_marca,
        LPAD(COALESCE(mp.mp_indtipt, 0), 2, '0') AS s_ind_tipo_tarjeta,
        COALESCE(mt.s_descripcion_banco, 'DESCONOCIDO') AS s_tipo_tarjeta,
        COALESCE(cp.s_descripcion_banco, 'NO DEFINIDO') AS s_producto,
        COALESCE(cu.cu_grupoliq, '') AS s_ciclo_facturacion,
        COALESCE(ea.ea_cat_homo, '') AS s_categoria_homologada,
        IF(ea.ea_tipcat = 'I', 'Individual', 'Consolidada') AS s_tipo_categoria,
        DATE_FORMAT(cu.cu_fecmodcat,'%Y/%m/%d %H:%i:%s') AS s_fecha_ult_cambio_categoria
    FROM emi_t_cuenta_medio_pago cu
    INNER JOIN emi_t_cta_medio_pago_ad cua 
        ON cu.cu_cuenta = cua.cua_cuenta
    INNER JOIN emi_t_medio_pago_tarjeta mp 
        ON cu.cu_cuenta = mp.mp_cuenta
        AND mp.mp_calpart = 'TI'
    INNER JOIN emi_t_dato_comun_persona p1 
        ON cu.cu_identcli = p1.p1_identcli
    INNER JOIN emi_cl_ente_ad ea 
        ON cu.cu_identcli = ea.ea_identcli
    LEFT JOIN adq_tc_m_catalogos cb 
        ON cb.s_nom_catalogo = 'CodigoBloqueo'
        AND cb.s_codigo_banco = cu.cu_codblq
    LEFT JOIN adq_tc_m_catalogos mt 
        ON mt.s_nom_catalogo = 'MarIndTarjeta'
        AND mt.s_codigo_banco = LPAD(COALESCE(mp.mp_codmar, 0), 2, '0')
    LEFT JOIN adq_tc_m_catalogos cp 
        ON cp.s_codigo_banco = cu.cu_producto COLLATE utf8mb4_general_ci
        AND cp.s_nom_catalogo = 'ProductoSubproducto'
    WHERE cu.cu_cuenta = TRIM(e_cuenta);

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_ccategoria_cuenta` TO `admin`@`%`;