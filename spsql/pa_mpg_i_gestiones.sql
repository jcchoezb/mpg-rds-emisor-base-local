/**********************************************************************
******/
/* Archivo:                   pa_mpg_i_gestiones.sp                */
/* Motor de Base:             MYSQL                                 */
/* Base de datos:             DB_TC_ODS_EMI                         */
/* Aplicacion:                Migración CREDIMATIC                 */
/* Servidor:                  AWS                                   */
/* Stored procedure:          pa_mpg_i_gestiones                   */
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
/* PROPOSITO: Procedimiento para insertar registros de gestiones   */
/* en la tabla adq_t_gestiones_bb validando tipo de gestion y      */
/* generando clave unica y secuencias correspondientes             */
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

DROP PROCEDURE IF EXISTS `pa_mpg_i_gestiones`;
DROP PROCEDURE IF EXISTS `db_tc_ods_emi`.`pa_mpg_i_gestiones`;;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_i_gestiones`(
    IN e_tipogestion INT,
    IN e_descripcion VARCHAR(400),
    IN e_canal VARCHAR(5),
    IN e_ejecutivo VARCHAR(30),
    IN e_tarjeta VARCHAR(20),
    IN e_monto DECIMAL(17,2),
    IN e_cuenta VARCHAR(20),
    OUT s_resultado BOOL
)
BEGIN
    DECLARE v_clave_unica VARCHAR(20) DEFAULT '';
    DECLARE v_numero_adq INT DEFAULT 0;
    DECLARE v_secuencia_adq INT DEFAULT 0;
    DECLARE v_mensaje VARCHAR(255) DEFAULT '';
    DECLARE v_empresa INT DEFAULT 1;
    DECLARE v_monto DECIMAL(17,2) DEFAULT 0;
    DECLARE v_tipo_gestion_existe INT DEFAULT 0;
    DECLARE v_error_msg VARCHAR(255) DEFAULT '';
    
    -- Handler para manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET s_resultado = FALSE;
        SET v_mensaje = 'Error inesperado en la ejecución del procedimiento';
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;
    
    -- Inicializar variables de salida
    SET s_resultado = FALSE;
    
    -- Validar parámetros de entrada
    IF e_tipogestion IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de gestión requerido';
    END IF;
    
    IF e_descripcion IS NULL OR TRIM(e_descripcion) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Descripción requerida';
    END IF;
    
    IF e_tarjeta IS NULL OR TRIM(e_tarjeta) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Número de tarjeta requerido';
    END IF;
    
    IF e_cuenta IS NULL OR TRIM(e_cuenta) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Número de cuenta requerido';
    END IF;
    
    -- Validar existencia del tipo de gestión usando JOIN
    SELECT COUNT(1)
    INTO v_tipo_gestion_existe
    FROM adq_tc_m_catalogos cat
    WHERE cat.s_nom_catalogo = 'TipoGestion' 
      AND cat.s_codigo_banco = e_tipogestion;
    
    IF v_tipo_gestion_existe < 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de gestión no existe';
    END IF;
    
    -- Generar clave única sin usar CONCAT en validaciones
    SET v_clave_unica = LEFT(TRIM(e_tarjeta), 6);
    SET v_clave_unica = CONCAT(v_clave_unica, RIGHT('000000000', 7 - LENGTH(TRIM(e_cuenta))));
    SET v_clave_unica = CONCAT(v_clave_unica, TRIM(e_cuenta));
    SET v_clave_unica = CONCAT(v_clave_unica, RIGHT('000', 3 - LENGTH(RIGHT(LEFT(TRIM(e_tarjeta), 11), 3))));
    SET v_clave_unica = CONCAT(v_clave_unica, RIGHT(LEFT(TRIM(e_tarjeta), 11), 3));
    SET v_clave_unica = CONCAT(v_clave_unica, RIGHT(TRIM(e_tarjeta), 4));
    
    -- Asignar monto con valor por defecto
    SET v_monto = COALESCE(e_monto, 0);
    
    -- Obtener siguientes números de secuencia
    SELECT COALESCE(MAX(ge_numero), 0) + 1 
    INTO v_numero_adq 
    FROM adq_t_gestiones_bb;
    
    SELECT COALESCE(MAX(ge_secuencia), 0) + 1 
    INTO v_secuencia_adq 
    FROM adq_t_gestiones_bb;
    
    -- Iniciar transacción
    START TRANSACTION;
    
    INSERT INTO adq_t_gestiones_bb (
        ge_empresa, ge_feproc, ge_numero, ge_secuencia, ge_fenaci,
        ge_tipogestion, ge_descripcion, ge_ejecutivo, ge_tarjeta,
        ge_clave_unica, ge_cuenta, ge_canal, ge_monto
    ) VALUES (
        v_empresa, NOW(), v_numero_adq, v_secuencia_adq, NOW(),
        e_tipogestion, TRIM(e_descripcion), TRIM(e_ejecutivo), TRIM(e_tarjeta),
        v_clave_unica, TRIM(e_cuenta), TRIM(e_canal), v_monto
    );
    
    COMMIT;
    
    -- Establecer resultado exitoso
    SET s_resultado = TRUE;
    SET v_mensaje = 'Gestión insertada correctamente';
    
    -- Retornar resultado
    SELECT 
        s_resultado AS s_codigo_error,
        v_mensaje AS s_mensaje,
        v_numero_adq AS s_numero_gestion,
        v_secuencia_adq AS s_secuencia_gestion;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_i_gestiones` TO `admin`@`%`;