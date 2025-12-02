/****************************************************************************/
/*	Archivo:		    pa_mpg_cta0129_rev_3.sp                             */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_cta0129_rev_3                                */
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
/*El ingreso de todas las comisiones sin IVA generadas por Gestión de       */
/*cobranza extrajudicial de 61 a 90 días vencidos para cuotas de $500 a $999*/ 
/*de tarjetas de crédito de Banco Bolivariano, con el Bin                   */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    02/Sep/2025  Iroute (W.Aguirre)     GPR-6546                       */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cta0129_rev_3;

DELIMITER $$
-- TA01290000    # de transacciones (pa_mpg_cta0129_rev_3) revenue
                                              
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cta0129_rev_3 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE,
    IN e_bin VARCHAR(6)
)
BEGIN
    DECLARE v_mensaje VARCHAR(500);
    DECLARE v_inddebcre VARCHAR(10);
    DECLARE v_tipimp VARCHAR(10);
    DECLARE v_indnorcor VARCHAR(10);

    -- obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'INDDEBCRE_CRE'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'TIPIMP_COM'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDNORCOR_NOR'  THEN pa_valor END)
    INTO v_inddebcre, v_tipimp, v_indnorcor
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';

    SELECT SUM(CI.ci_impbrueco) 
    FROM emi_t_recibo_impagado RI
    INNER JOIN emi_t_contrato_impagado IC
        ON RI.ri_codent = IC.ic_codent
        AND RI.ri_centalta = IC.ic_centalta
        AND RI.ri_cuenta = IC.ic_cuenta
    INNER JOIN emi_t_movi_recibo_impaga MI
        ON RI.ri_numsecimp = MI.mi_numsecimp
    INNER JOIN emi_t_medio_pago_tarjeta MP
        ON RI.ri_codent = MP.mp_codent
        AND RI.ri_centalta = MP.mp_centalta
        AND RI.ri_cuenta = MP.mp_cuenta
    INNER JOIN emi_t_c_e_mov_reci_impag CI 
        ON MI.mi_numsecimp = CI.ci_numsecimp
        AND MI.mi_nummovimp = CI.ci_nummovimp
    WHERE RI.ri_fecenvcob >= e_fecha_inicio 
			AND RI.ri_fecenvcob <= e_fecha_fin
        AND IC.ic_ndiasimpag >= 61 
				AND IC.ic_ndiasimpag <= 90
        AND RI.ri_impago >=  500 
				AND RI.ri_impago <= 999
        AND MP.mp_inddebcre = v_inddebcre
        AND LEFT(MP.mp_pan, 6) = e_bin
        AND MI.mi_indnorcor = v_indnorcor
        AND CI.ci_tipimp = v_tipimp;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cta0129_rev_3 TO 'admin'@'%';
