/****************************************************************************/
/*	Archivo:		    pa_mpg_cta0001_tra_3.sp                             */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_cta0001_tra_3                                */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-5610                                            */
/*	Disenado por:		Iroute (W.Aguirre)                                  */
/*	Fecha de escritura:	29/Ago/2025                                         */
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
/*Es la cantidad de Transacciones únicas por Emisión de referencias         */
/*bancarias de tarjetas de crédito y prepago de Banco Bolivariano con el    */
/*bin                                                                       */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    29/Ago/2025  Iroute (W.Aguirre)     GPR-5610                       */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cta0001_tra_3;

DELIMITER $$
-- TA00010000    # de transacciones (pa_mpg_cta0001_tra_3) 
                                      
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cta0001_tra_3 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE,
    IN e_bin VARCHAR(6)
)
BEGIN
    SELECT COUNT(DISTINCT OP.op_secope) 
    FROM emi_t_operacion_od OP
    LEFT JOIN emi_t_concep_eco CE
       ON CE.ce_codent = OP.OP_codent
       AND CE.ce_numorden = OP.OP_numorden
       AND CE.ce_cuenta = OP.OP_cuenta
       AND CE.ce_pan = OP.OP_pan
    WHERE OP.op_fecfac 
		BETWEEN e_fecha_inicio 
			AND e_fecha_fin
       AND LEFT(OP.op_pan, 6) = e_bin 
       AND OP.op_tipofac = '502' 
       AND OP.op_indnorcor = '0'
       AND OP.op_indmovanu = '0'
       AND OP.op_indret = '0'
       AND OP.op_inddebcre 
		IN ('1','4','5','6')
       AND CE.ce_codconeco 
		IN ('570014','500076');
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cta0001_tra_3 TO 'admin'@'%';
