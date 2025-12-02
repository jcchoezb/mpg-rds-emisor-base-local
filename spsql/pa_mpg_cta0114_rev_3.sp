/****************************************************************************/
/*	Archivo:		    pa_mpg_cta0114_rev_3.sp                             */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_cta0114_rev_3                                */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-5610                                            */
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
/*cobranza extrajudicial de 1 a 30 días vencidos para cuotas de $100 a $199 */ 
/*de tarjetas de crédito de Banco Bolivariano, con el Bin                   */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    02/Sep/2025  Iroute (W.Aguirre)     GPR-5610                       */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cta0114_rev_3;

DELIMITER $$
-- TA01140000    # de transacciones (pa_mpg_cta0114_rev_3) revenue
                                              
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cta0114_rev_3 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE,
    IN e_bin VARCHAR(6)
)
BEGIN
    SELECT SUM(CE.ce_impbrueco) 
    FROM emi_t_concep_eco CE
    LEFT JOIN emi_t_operacion_od OP 
        ON OP.op_cuenta = CE.ce_cuenta 
        AND OP.op_numextcta = CE.ce_numextcta 
        AND OP.op_nummovext = CE.ce_nummovext
    WHERE OP.op_tipofac = '502'
        AND OP.op_fecfac 
			BETWEEN e_fecha_inicio 
				AND e_fecha_fin
        AND LEFT(OP.op_pan, 6) = e_bin
        AND OP.op_inddebcre = '1'
        AND CE.ce_tipimp = '02'
        AND CE.ce_codconeco = '500678';
END$$
DELIMITER ;


GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cta0114_rev_3 TO 'admin'@'%';
