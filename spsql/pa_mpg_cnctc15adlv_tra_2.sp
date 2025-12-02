/****************************************************************************/
/*	Archivo:		    pa_mpg_cnctc15adlv_tra_2.sp                         */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:		    Migración CREDIMATIC                                */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_cnctc15adlv_tra_2                            */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-5610                                            */
/*	Disenado por:		Iroute (W.Aguirre)                                  */
/*	Fecha de escritura:	28/Ago/2025                                         */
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
/*Es el número de transacciones rotativas únicas con tarjetas de crédito de */
/*la marca VISA de EMISORES LOCALES (bines no propios) en comercios afiliados*/
/*a Banco Bolivariano                                                       */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR                  RATIONAL                       */
/*  1    28/Ago/2025  Iroute (W.Aguirre)     GPR-5610                       */
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cnctc15adlv_tra_2;

DELIMITER $$
-- NCTC000015.ADLV    # de transacciones
               
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cnctc15adlv_tra_2 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE
)
BEGIN
    SELECT COUNT(1)
    FROM DB_TC_ODS_EMI.adq_t_operac_diaria_op OP
    LEFT JOIN DB_TC_ODS_EMI.adq_t_operac_diaria_oa OA 
        ON OA.oa_secope = OP.op_secope
        AND OA.oa_refremori = OP.op_numrefrem
        AND OA.oa_reffacremori = OP.op_numreffacrem
    WHERE OP.op_fecfac 
		BETWEEN e_fecha_inicio 
			AND e_fecha_fin
        AND OP.op_inddebcre = '1'
        AND OP.op_codmar = '1'
        AND OA.oa_indlocal = '1'
        AND OA.oa_indajena = 'S'
        AND OA.oa_tipocred = '1'
        AND OP.op_indnorcor = '0'
        AND (OP.op_inderror = '' 
			OR OP.op_inderror IS NULL);
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cnctc15adlv_tra_2 TO 'admin'@'%';
