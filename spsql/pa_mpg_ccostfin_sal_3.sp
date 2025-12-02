/****************************************************************************/
/*	Archivo:			pa_mpg_ccostfin_sal_3.sp                            */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_ccostfin_sal_3                               */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6546                                          	*/
/*	Disenado por:		Iroute (Wilson Aguirre)                             */
/*	Fecha de escritura:	11/Sep/2025                                         */
/*	Ult.Referencia:		REF 1                                               */
/****************************************************************************/
/*				IMPORTANTE                                               	*/
/*	"Este programa es parte de los paquetes bancarios propiedad de       	*/
/*	BANCO BOLIVARIANO S.A.                                               	*/
/*	Su uso no autorizado queda expresamente prohibido asi como             	*/
/*	cualquier alteracion o agregado hecho por alguno de sus                	*/
/*	usuarios sin el debido consentimiento por escrito de la                	*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."      	*/
/****************************************************************************/
/*				PROPOSITO:                                              	*/
/*	Calcular la deuda total de capital para tarjetas en un rango de      	*/
/*	fechas y BIN especificado, considerando saldos y recibos impagados,  	*/
/*	filtrando registros válidos.                                         	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                       	*/
/****************************************************************************/
/*  REF  FECHA        AUTOR                 RATIONAL                      	*/
/*  1    11/Sep/2025  Iroute (Wilson Aguirre)  GPR-6546                   	*/
/*       Creación inicial del procedimiento con buenas prácticas          	*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_ccostfin_sal_3;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_ccostfin_sal_3;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_ccostfin_sal_3 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE,
    IN e_bin VARCHAR(6),
    OUT s_DeudaTotalCapital DECIMAL(17,2)
)
BEGIN
    DECLARE v_mensaje VARCHAR(255);

    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Calculo de deuda total
    SELECT
        SUM(
            (CASE WHEN LC.lc_sig_saldiscre1 = '-' THEN LC.lc_saldiscre1 * -1 ELSE LC.lc_saldiscre1 END) +
            (CASE WHEN LC.lc_sig_saldiscrec1 = '-' THEN LC.lc_saldiscrec1 * -1 ELSE LC.lc_saldiscrec1 END) +
            COALESCE(RI.ri_imprec, 0)
        )
    INTO s_DeudaTotalCapital
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_limite_cuenta LC
        ON MP.mp_cuenta = LC.lc_cuenta
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_cuenta = CU.cu_cuenta
    LEFT JOIN emi_t_desg_x_lin_ult_reci DR
        ON CU.cu_codent = DR.dr_codent
        AND CU.cu_centalta = DR.dr_centalta
        AND CU.cu_cuenta = DR.dr_cuenta
    LEFT JOIN emi_t_recibo_impagado RI
        ON CU.cu_codent = RI.ri_codent
        AND CU.cu_centalta = RI.ri_centalta
        AND CU.cu_cuenta = RI.ri_cuenta
    WHERE 
        MP.mp_processdate BETWEEN e_FechaInicio AND e_FechaFin
        AND MP.mp_pan BETWEEN CONCAT(e_bin, '0000000000000') AND CONCAT(e_bin, '9999999999999') -- mantiene índice
        AND CU.cu_indcastaut <> 'F'
        AND (DR.dr_situarec IN ('0', '4', '5') OR DR.dr_situarec IS NULL);
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_ccostfin_sal_3 TO 'admin'@'%';
