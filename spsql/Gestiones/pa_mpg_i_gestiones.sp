/*********************************************************************/
/* Archivo:                   pa_mpg_i_gestiones.sql                 */
/* Motor de Base:             MYSQL                                  */
/* Base de datos:             DB_TC_ODS_EMI                          */
/* Aplicacion:                Migración CREDIMATIC                   */
/* Servidor:                  AWS                                    */
/* Stored procedure:          pa_mpg_i_gestiones                     */
/* Procesamiento:             OLTP                                   */
/* Ult.ControlTarea:          GPR-5610                               */
/* Disenado por:              Iroute (Angel Zambrano)                */
/* Fecha de escritura:        29/Ago/2025                            */
/* Ult.Referencia:            REF 1                                  */
/*********************************************************************/
/* IMPORTANTE                                                        */
/* "Este programa es parte de los paquetes bancarios propiedad de    */
/* BANCO BOLIVARIANO S.A.                                            */
/* Su uso no autorizado queda expresamente prohibido asi como        */
/* cualquier alteracion o agregado hecho por alguno de sus           */
/* usuarios sin el debido consentimiento por escrito de la           */
/* Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."   */
/*********************************************************************/
/* PROPOSITO: Procedimiento para insertar registros de gestiones     */
/* en la tabla adq_t_gestiones_bb validando tipo de gestion y        */
/* generando clave unica y secuencias correspondientes               */
/*********************************************************************/
/* MODIFICACIONES:                                                   */
/*********************************************************************/
/* REF FECHA      AUTOR              RATIONAL                        */
/* 1   29/Ago/2025 Iroute (A.Zambrano) GPR-5610                      */
/*     Correción de nomenclatura, manejo de errores y estructura     */
/*     según estándares bancarios                                    */
/*********************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_i_gestiones`;
DROP PROCEDURE IF EXISTS `DB_TC_ODS_EMI`.`pa_mpg_i_gestiones`;;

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
    -- Variables de secuencias y clave única
    DECLARE v_clave_unica VARCHAR(20);
    DECLARE v_numero_adq INT;
    DECLARE v_secuencia_adq INT;

    -- Variables de control y locales
    DECLARE v_mensaje VARCHAR(255);
    DECLARE v_empresa INT;
    DECLARE v_monto DECIMAL(17,2);
    DECLARE v_tipo_gestion_existe INT;
    DECLARE v_error_msg VARCHAR(512);

    -- Handler para manejo de errores (SOLO SIGNAL)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
        v_error_msg = MESSAGE_TEXT;
        ROLLBACK;
        SELECT FALSE INTO s_resultado;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_error_msg;
    END;

    -- Inicializar variables de salida
    SELECT FALSE INTO s_resultado;
    SELECT 1 INTO v_empresa;
    
    -- Normalizar y asignar monto
    SELECT COALESCE(e_monto, 0) INTO v_monto;

    -- VALIDACIONES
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
    
    -- Validar existencia del tipo de gestión
    SELECT COUNT(1)
    INTO v_tipo_gestion_existe
    FROM adq_tc_m_catalogos cat
    WHERE cat.s_nom_catalogo = 'TipoGestion' 
      AND CAST(cat.s_codigo_banco AS UNSIGNED) = e_tipogestion;
    
    IF v_tipo_gestion_existe < 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de gestión no existe';
    END IF;
    
    -- OBTENER SECUENCIAS Y CLAVE ÚNICA
    
    -- Generar clave única
    SELECT CONCAT(
        LEFT(TRIM(e_tarjeta), 6), 
        LPAD(TRIM(e_cuenta), 9, '0'), 
        SUBSTRING(TRIM(e_tarjeta), 9, 3), 
        RIGHT(TRIM(e_tarjeta), 4)
    ) INTO v_clave_unica;
    
    -- Obtener siguiente número de gestión (v_numero_adq)
    SELECT COALESCE(MAX(ge_numero), 0) + 1 
    INTO v_numero_adq 
    FROM adq_t_gestiones_bb;
    
    -- Obtener siguiente secuencia de gestión (v_secuencia_adq)
    SELECT COALESCE(MAX(ge_secuencia), 0) + 1 
    INTO v_secuencia_adq 
    FROM adq_t_gestiones_bb;
    
    -- INICIO DE TRANSACCIÓN
    START TRANSACTION;
    
    -- INSERCIÓN
    INSERT INTO adq_t_gestiones_bb (
        ge_empresa, ge_feproc, ge_numero, ge_secuencia, ge_fenaci,
        ge_tipogestion, ge_descripcion, ge_ejecutivo, ge_tarjeta,
        ge_clave_unica, ge_cuenta, ge_canal, ge_monto
    ) VALUES (
        v_empresa, NOW(), v_numero_adq, v_secuencia_adq, NOW(),
        e_tipogestion, TRIM(e_descripcion), TRIM(e_ejecutivo), TRIM(e_tarjeta),
        v_clave_unica, TRIM(e_cuenta), TRIM(e_canal), v_monto
    );
    
    -- FINALIZACIÓN
    COMMIT;
    
    SELECT TRUE INTO s_resultado;
    SELECT 'Gestión insertada correctamente' INTO v_mensaje;
    
    SELECT 
        s_resultado AS s_codigo_error,
        v_mensaje AS s_mensaje,
        v_numero_adq AS s_numero_gestion,
        v_secuencia_adq AS s_secuencia_gestion;

END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_i_gestiones` TO `admin`@`%`;