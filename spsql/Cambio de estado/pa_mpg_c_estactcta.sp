
/****************************************************************************/
/*	Archivo:			pa_mpg_c_estactcta.sp                                */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_estactcta                                   */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6531                                            */
/*	Disenado por:		Iroute (Stalin Consuegra)                           */
/*	Fecha de escritura:	25/Ago/2025                                         */
/*	Ult.Referencia:		REF 1                                               */
/****************************************************************************/
/*						IMPORTANTE                                          */
/*	"Este programa es parte de los paquetes bancarios propiedad de          */
/*	BANCO BOLIVARIANO S.A.                                                  */
/*	Su uso no autorizado queda expresamente prohibido asi como              */
/*	cualquier alteracion o agregado hecho por alguno de sus                 */
/*	usuarios sin el debido consentimiento por escrito de la                 */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*	PROPOSITO:	Consulta del estado actual de una cuenta y su mapeo BB.     */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         	RATIONAL                             */
/*  1    25/Ago/2025  Iroute (Stalin Consuegra)  GPR-6531                    */
/*  Creación inicial                                                        */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_c_estactcta;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_c_estactcta;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_c_estactcta(
    IN e_cta VARCHAR(20)
)
main: BEGIN
    /**********************/
    /* Declaración vars   */
    /**********************/
    DECLARE v_estado_id           INT;
    DECLARE v_fecha_cambio        DATETIME;

    DECLARE v_codigo_estado       VARCHAR(10);
    DECLARE v_descripcion         VARCHAR(255);
    DECLARE v_fecha_modificacion  DATETIME;

    DECLARE v_mensaje             VARCHAR(4000);

    /**********************************************/
    /* Manejador de errores estándar del sistema   */
    /**********************************************/
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = v_mensaje;
    END;

    /**********************/
    /* Validación entrada */
    /**********************/
    IF e_cta IS NULL OR TRIM(e_cta) = '' THEN
        SELECT
            'N/A'        AS s_codigo_estado,
            'Número de cuenta requerido' AS s_descripcion,
            NULL         AS s_fecha_modificacion,
            'INVALID_INPUT' AS s_status,
            COALESCE(e_cta, 'NULL') AS s_cuenta_consultada;
        LEAVE main;  -- <-- CORRECTO: salir del bloque label 'main'
    END IF;

    /********************************************************/
    /* Obtiene último estado vigente de la cuenta           */
    /********************************************************/
    SELECT
        h.he_est_act,
        h.he_fec_camb
    INTO
        v_estado_id,
        v_fecha_cambio
    FROM emi_t_hist_esta_cta_tarj h
    WHERE h.he_cta_tarj   = TRIM(e_cta)
      AND h.he_tip_ent    = 0
      AND h.he_ult_est    = 1
      AND h.he_est_reg    = 1
    ORDER BY h.he_fec_camb DESC, h.he_id_tx DESC
    LIMIT 1;

    /***************************************/
    /* Mapeo BB del estado                 */
    /***************************************/
    IF v_estado_id IS NOT NULL THEN

        SELECT
            CASE
                WHEN bb.eb_uso_codigo = 0 THEN bb.eb_cod_estado_bb
                WHEN bb.eb_uso_codigo = 1 THEN bb.eb_cod_estado_hist
                ELSE bb.eb_cod_estado_bb
            END,
            bb.eb_descripcion_estado
        INTO
            v_codigo_estado,
            v_descripcion
        FROM emi_h_estado_ctatarj_bb bb
        WHERE bb.eb_id_estado       = v_estado_id
          AND bb.eb_tipo_producto   = 0
          AND bb.eb_estado_registro = 0
        LIMIT 1;

        -- Asignamos fecha de modificación usando SELECT INTO para seguir el estándar
        SELECT v_fecha_cambio INTO v_fecha_modificacion;

    END IF;

    /*********************/
    /* Salida final     */
    /*********************/
    SELECT
        COALESCE(v_codigo_estado, 'N/A')                AS s_codigo_estado,
        COALESCE(v_descripcion, 'Estado no encontrado') AS s_descripcion,
        v_fecha_modificacion                            AS s_fecha_modificacion,
        CASE
            WHEN v_estado_id IS NULL THEN 'NOT_FOUND'
            WHEN v_codigo_estado IS NULL THEN 'MAPPING_NOT_FOUND'
            ELSE 'SUCCESS'
        END                                             AS s_status,
        TRIM(e_cta)                                     AS s_cuenta_consultada;

END main ;;   -- <-- cerramos el bloque con la etiqueta 'main'
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_c_estactcta TO 'admin'@'%';
