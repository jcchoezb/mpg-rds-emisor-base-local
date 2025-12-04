/****************************************************************************/
/*	Archivo:			pa_mpg_chistbol.sp                                  */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_chistbol                              */
/*	Procesamiento:		BATCH                                         */
/*	Ult.ControlTarea:	GPR-6544                                       */
/*	Disenado por:		Iroute (Francisco Gomez)                                              */
/*	Fecha de escritura:	25/Ago/2025                                     */
/*	Ult.Referencia:		REF 1                                              */
/****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/****************************************************************************/
/*	PROPOSITO:	Consulta el estado actual y el estado anterior de una                                                                      */
/* tarjeta (PAN) en el histórico de boletines (boletín de seguridad).                                                                                  */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Francisco Gomez)        GPR-6544                        */
/*	     Creación inicial del SP                                                                             */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_chistbol;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_chistbol;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_chistbol( -- Nomenclatura: pa_mpg_chistbol (Consulta, Histórico Boletín)
    -- Parámetros de entrada (Prefijo e_)
    IN e_numero_tarjeta VARCHAR(22)
)
BEGIN
    -- Declaración de variables
    DECLARE v_mensaje TEXT;

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica principal del SP
    SELECT
        mp.mp_excfile AS execpcionFile,
        bb.eb_cod_estado_bb AS estadoActual,
        bb.eb_desc_estado AS descripcionEstado,
        et.he_fec_camb AS fechaEstado,
        COALESCE(bb_prev.eb_cod_estado_bb, bb.eb_cod_estado_bb) AS estadoAnteriorCodigo,
        COALESCE(bb_prev.eb_desc_estado, bb.eb_desc_estado) AS estadoAnteriorDescripcion,
        COALESCE(et_prev.he_fec_camb, et.he_fec_camb) AS fechaEstadoAnterior
    FROM
        emi_t_medio_pago_tarjeta mp
    INNER JOIN -- Uso de INNER JOIN
        emi_t_hist_esta_cta_tarj et
        ON et.he_tarj = mp.mp_pan
    INNER JOIN -- Uso de INNER JOIN
        emi_h_estado_ctatarj_bb bb
        ON et.he_est_act = bb.eb_id_estado
    LEFT JOIN
        emi_t_hist_esta_cta_tarj et_prev
        ON et_prev.he_tarj = mp.mp_pan
        AND et_prev.he_ult_est = 0
    LEFT JOIN
        emi_h_estado_ctatarj_bb bb_prev
        ON et_prev.he_est_act = bb_prev.eb_id_estado
    WHERE
        mp.mp_pan = e_numero_tarjeta AND et.he_ult_est = 1
    ORDER BY
        et_prev.he_fec_camb DESC
    LIMIT 1;

END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_chistbol TO 'admin'@'%';