/*************************************************************************/
/* Archivo:                   pa_mpg_i_gpa_mpg_a_categoria_interna.sql   */
/* Motor de Base:             MYSQL                                      */
/* Base de datos:             DB_TC_ODS_EMI                              */
/* Aplicacion:                Migración CREDIMATIC                       */
/* Servidor:                  AWS                                        */
/* Stored procedure:          pa_mpg_i_gestiones                         */
/* Procesamiento:             OLTP                                       */
/* Ult.ControlTarea:          GPR-5610                                   */
/* Disenado por:              Iroute (Angel Zambrano)                    */
/* Fecha de escritura:        29/Ago/2025                                */
/* Ult.Referencia:            REF 1                                      */
/*************************************************************************/
/* IMPORTANTE                                                            */
/* "Este programa es parte de los paquetes bancarios propiedad de        */
/* BANCO BOLIVARIANO S.A.                                                */
/* Su uso no autorizado queda expresamente prohibido asi como            */
/* cualquier alteracion o agregado hecho por alguno de sus               */
/* usuarios sin el debido consentimiento por escrito de la               */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."       */
/*************************************************************************/
/* PROPOSITO: Actualizar la categoria interna de una cuenta de           */
/* tarjeta de credito, validando la existencia de la categoria           */
/* y generando la informacion de gestion correspondiente                 */
/*************************************************************************/
/* MODIFICACIONES:                                                       */
/*************************************************************************/
/* REF FECHA      AUTOR              RATIONAL                            */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                          */
/*     Correción de nomenclatura, manejo de errores y estructura         */
/*     según estándares bancarios                                        */
/*************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_a_categoria_interna`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_a_categoria_interna`;;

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
  DECLARE v_cua_id INT;
  DECLARE v_cua_cat_anterior CHAR(1);
  DECLARE v_cua_tipcamcat CHAR(1);
  DECLARE v_descripcion_tipo_cambio VARCHAR(20);
  DECLARE v_categoria_existe INT;
  DECLARE v_error_msg VARCHAR(512);

  -- Handler para manejo de errores centralizado (Rollback en caso de SQLEXCEPTION)
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_error_msg = MESSAGE_TEXT;
    ROLLBACK;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
  END;
  
  -- Iniciar la transacción
  START TRANSACTION;

  -- ===============================================
  -- VALIDACIONES DE ENTRADA Y NORMALIZACIÓN
  -- ===============================================
  SELECT TRIM(e_cuenta), TRIM(e_nueva_cat), TRIM(e_nuevo_tipcamcat) INTO e_cuenta, e_nueva_cat, e_nuevo_tipcamcat;

  IF e_cuenta IS NULL OR e_cuenta = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Número de cuenta requerido';
  END IF;
  
  IF e_nueva_cat IS NULL OR e_nueva_cat = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Categoría interna requerida';
  END IF;
  
  IF e_nuevo_tipcamcat IS NULL OR e_nuevo_tipcamcat = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de cambio de categoría requerido';
  END IF;

  -- ===============================================
  -- VALIDAR EXISTENCIA DE CUENTA
  -- ===============================================
  SELECT cua.cua_id, cua.cua_cat_ind, cua.cua_tipcamcat
  INTO v_cua_id, v_cua_cat_anterior, v_cua_tipcamcat
  FROM emi_t_cta_medio_pago_ad AS cua
  WHERE cua.cua_cuenta = e_cuenta
  LIMIT 1;

  -- Si la cuenta no existe, se usa SIGNAL para propagar el error
  IF v_cua_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cuenta no existe';
  END IF;

  -- ===============================================
  -- VALIDAR CATEGORÍA INTERNA
  -- ===============================================
  SELECT COUNT(1)
  INTO v_categoria_existe
  FROM adq_tc_m_parametros
  WHERE pa_parent = 'CAT_INTERNA' 
    AND pa_nombre = e_nueva_cat 
    AND pa_estado = 'A';

  -- Si la categoría no existe, se usa SIGNAL para propagar el error
  IF v_categoria_existe = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoría interna no existe o no está activa';
  END IF;

  -- ===============================================
  -- ACTUALIZAR CATEGORÍA
  -- ===============================================
  UPDATE emi_t_cta_medio_pago_ad
  SET 
    cua_cat_ind = e_nueva_cat, 
    cua_tipcamcat = e_nuevo_tipcamcat, 
    cua_cat_process = 'N'
  WHERE cua_id = v_cua_id;

  -- ===============================================
  -- OBTENER DATOS DE SALIDA Y GESTIÓN
  -- ===============================================
  -- Descripción tipo de cambio
  SELECT CASE WHEN e_nuevo_tipcamcat = 'T' THEN 'Temporal' ELSE 'Definitivo' END
  INTO v_descripcion_tipo_cambio;

  -- Tipo de gestión desde parámetros
  SELECT CAST(pa_valor AS UNSIGNED)
  INTO s_tipo_gestion
  FROM adq_tc_m_parametros
  WHERE pa_nombre = 'CATIPOGESTION' 
    AND pa_estado = 'A'
  LIMIT 1;

  -- PAN titular
  SELECT mp_pan
  INTO s_tarjeta
  FROM emi_t_medio_pago_tarjeta
  WHERE mp_cuenta = e_cuenta
    AND mp_calpart = 'TI'
  LIMIT 1;

  -- Asignar valores a parámetros de salida (Resultado de éxito)
  SELECT 0 INTO s_resultado;
  SELECT CONCAT('La categoría interna se ha cambiado a ', e_nueva_cat, ' (', v_descripcion_tipo_cambio, ')') INTO s_mensaje;
  SELECT CONCAT('Cat anterior ', COALESCE(v_cua_cat_anterior, ''), ' Cat actual ', e_nueva_cat, ' (', v_descripcion_tipo_cambio, ')') INTO s_mensaje_gestion;

  -- Finalizar la transacción
  COMMIT;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_a_categoria_interna` TO `admin`@`%`;