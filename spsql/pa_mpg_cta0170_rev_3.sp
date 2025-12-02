/****************************************************************************/
/*	Archivo:		    pa_mpg_cta0170_rev_3.sp                             */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_cta0170_rev_3                                */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6546                                            */
/*	Disenado por:		Iroute (W.Aguirre)                                  */
/*	Fecha de escritura:	02/Sep/2025                                         */
/*	Ult.Referencia:		REF 1                                               */
/****************************************************************************/
/*			                  IMPORTANTE                                    */
/*	"Este programa es parte de los paquetes bancarios propiedad de          */
/*	BANCO BOLIVARIANO S.A.                                                  */
/*	Su uso no autorizado queda expresamente prohibido asi como              */
/*	cualquier alteracion o agregado hecho por alguno de sus                 */
/*	usuarios sin el debido consentimiento por escrito de la                 */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*	                          PROPOSITO:	                                */
/*El ingreso de todas las comisiones sin IVA generadas por Consumos en      */
/*gasolineras con tarjetas de crédito, débito o prepago (tarjetas propias en*/
/* red de adquirencia de otra entidad) para tarjetas de crédito de Banco    */
/*Bolivariano, con el Bin                                                   */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    02/Sep/2025  Iroute (W.Aguirre)     GPR-6546                       */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cta0170_rev_3;

DELIMITER $$
-- TA01700000    # de transacciones (pa_mpg_cta0170_rev_3) revenue
                                              
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cta0170_rev_3 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE,
    IN e_bin VARCHAR(6)
)
BEGIN
    DECLARE v_mensaje VARCHAR(500);
    DECLARE v_tipofac VARCHAR(10);
    DECLARE v_inddebcre VARCHAR(10);
    DECLARE v_tipimp VARCHAR(10);
    DECLARE v_codconeco VARCHAR(25);

    -- obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'TIPOFAC_CCD'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDDEBCRE_ALL'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'TIPIMP_COM'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'CODCONECO_CTSD'  THEN pa_valor END)
    INTO v_tipofac, v_inddebcre, v_tipimp, v_codconeco
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';

    SELECT SUM(CE.ce_impbrueco) 
    FROM emi_t_concep_eco CE
    LEFT JOIN emi_t_operacion_od OP 
        ON OP.op_cuenta = CE.ce_cuenta 
        AND OP.op_numextcta = CE.ce_numextcta 
        AND OP.op_nummovext = CE.ce_nummovext
    WHERE OP.op_tipofac = v_tipofac
        AND OP.op_tipofac = v_tipofac
        AND OP.op_tipofac = v_tipofac
        AND LEFT(OP.op_pan, 6) = e_bin
        AND FIND_IN_SET(OP.op_inddebcre, v_inddebcre)
        AND CE.ce_tipimp = v_tipimp
        AND FIND_IN_SET(CE.ce_codconeco, v_codconeco);
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cta0170_rev_3 TO 'admin'@'%';
