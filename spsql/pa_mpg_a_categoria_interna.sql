/**********************************************************************
******/
/* Archivo:                   pa_mpg_a_categoria_interna.sp          */
/* Motor de Base:             MYSQL                                 */
/* Base de datos:             DB_TC_ODS_EMI                         */
/* Aplicacion:                Migración CREDIMATIC                 */
/* Servidor:                  AWS                                   */
/* Stored procedure:          pa_mpg_a_categoria_interna            */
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
/* PROPOSITO: Actualizar la categoria interna de una cuenta de     */
/* tarjeta de credito, validando la existencia de la categoria     */
/* y generando la informacion de gestion correspondiente           */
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

DROP PROCEDURE IF EXISTS `pa_mpg_a_categoria_interna`;
DROP PROCEDURE IF EXISTS `db_tc_ods_emi`.`pa_mpg_a_categoria_interna`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_a_categoria_interna`(
    IN e_cuenta VARCHAR(12), 
    IN e_nueva_cat CHAR(1),
    IN e_nuevo_tipcamcat CHAR(1), 
    OUT s_resultado INT,
    OUT s_mensaje VARCHAR(100),
    OUT s_mensaje_gestion VARCHAR(100),
    OUT s_tipo_gestion INT, 
    OUT s_tarjeta VARCHAR(22)
)
BEGIN
    DECLARE v_cua_id INT DEFAULT NULL;
    DECLARE v_cua_cat_anterior CHAR(1) DEFAULT NULL;
    DECLARE v_cua_tipcamcat CHAR(1) DEFAULT NULL;
    DECLARE v_descripcion_tipo_cambio VARCHAR(20) DEFAULT NULL;
    DECLARE v_categoria_existe INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        SET s_resultado = -1;
        SET s_mensaje = 'Error inesperado en la ejecución del procedimiento';
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Inicializar variables de salida
    SET s_resultado = 2;
    SET s_mensaje = '';
    SET s_mensaje_gestion = '';
    SET s_tipo_gestion = NULL;
    SET s_tarjeta = '';
    
    -- Validar parámetros de entrada
    IF e_cuenta IS NULL OR TRIM(e_cuenta) = '' THEN
        SET s_resultado = 4;
        SET s_mensaje = 'Número de cuenta requerido';
        LEAVE;
    END IF;
    
    IF e_nueva_cat IS NULL OR TRIM(e_nueva_cat) = '' THEN
        SET s_resultado = 5;
        SET s_mensaje = 'Categoria interna requerida';
        LEAVE;
    END IF;
    
    IF e_nuevo_tipcamcat IS NULL OR TRIM(e_nuevo_tipcamcat) = '' THEN
        SET s_resultado = 6;
        SET s_mensaje = 'Tipo de cambio de categoria requerido';
        LEAVE;
    END IF;
    
    -- Obtener información de la cuenta
    SELECT cua.cua_id
    INTO v_cua_id
    FROM emi_t_cta_medio_pago_ad cua
    WHERE cua.cua_cuenta = TRIM(e_cuenta)
    LIMIT 1;
    
    -- Validar existencia de la categoria interna
    SELECT COUNT(1)
    INTO v_categoria_existe
    FROM adq_tc_m_parametros 
    WHERE pa_parent = 'CAT_INTERNA' 
      AND pa_nombre = TRIM(e_nueva_cat) COLLATE utf8mb4_general_ci;
    
    IF v_categoria_existe = 0 THEN
        SET s_resultado = 3;
        SET s_mensaje = 'La categoria interna no existe';
    ELSE
        IF v_cua_id IS NOT NULL THEN
            -- Obtener categoria anterior antes de la actualización
            SELECT cua_cat_ind, cua_tipcamcat 
            INTO v_cua_cat_anterior, v_cua_tipcamcat 
            FROM emi_t_cta_medio_pago_ad 
            WHERE cua_id = v_cua_id;
            
            -- Actualizar la categoria
            UPDATE emi_t_cta_medio_pago_ad
            SET
                cua_cat_ind = TRIM(e_nueva_cat),
                cua_tipcamcat = TRIM(e_nuevo_tipcamcat),
                cua_cat_process = 'N'
            WHERE cua_id = v_cua_id;
            
            SET s_resultado = 0;
            
            -- Determinar descripción del tipo de cambio
            IF TRIM(e_nuevo_tipcamcat) = 'T' THEN
                SET v_descripcion_tipo_cambio = 'Temporal';
            ELSE
                SET v_descripcion_tipo_cambio = 'Definitivo';
            END IF;
            
            -- Generar mensaje de gestión
            SET s_mensaje_gestion = CONCAT(
                'Cat anterior ', COALESCE(v_cua_cat_anterior, ''), 
                ' Cat actual ', TRIM(e_nueva_cat), 
                ' (', v_descripcion_tipo_cambio, ')'
            );
            
            -- Obtener tipo de gestión
            SELECT CAST(pa_valor AS UNSIGNED)
            INTO s_tipo_gestion 
            FROM adq_tc_m_parametros 
            WHERE pa_nombre = 'CATIPOGESTION' 
            LIMIT 1;
            
            -- Obtener PAN de la tarjeta titular
            SELECT mp_pan 
            INTO s_tarjeta 
            FROM emi_t_medio_pago_tarjeta 
            WHERE mp_cuenta = TRIM(e_cuenta) 
              AND mp_calpart = 'TI'
            LIMIT 1;
            
            -- Mensaje de éxito
            SET s_mensaje = CONCAT(
                'La categoria interna se ha cambiado a ', TRIM(e_nueva_cat), 
                ' (', v_descripcion_tipo_cambio, ')'
            );
        ELSE
            SET s_resultado = 1;
            SET s_mensaje = 'La cuenta no existe';
        END IF;
    END IF;
    
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_a_categoria_interna` TO `admin`@`%`;