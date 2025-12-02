/****************************************************************************/
/*	Archivo:			pa_mpg_cadqm_tra_2.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cadqm_tra_2                           		*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6546                                      		*/
/*	Disenado por:		Iroute (Wilson Aguirre)			      				*/
/*	Fecha de escritura:	25/Ago/2025                                   		*/
/*	Ult.Referencia:		REF 1                                         		*/
/****************************************************************************/
/*				IMPORTANTE                                    				*/
/*	"Este programa es parte de los paquetes bancarios propiedad de        	*/
/*	BANCO BOLIVARIANO S.A.                                                	*/
/*	Su uso no autorizado queda expresamente prohibido asi como            	*/
/*	cualquier alteracion o agregado hecho por alguno de sus               	*/
/*	usuarios sin el debido consentimiento por escrito de la               	*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."       	*/
/****************************************************************************/
/*				PROPOSITO:													*/
/*	Contar la cantidad de op_secope distintos en la tabla 					*/
/*  adq_t_operac_diaria_op dentro del rango de fechas          				*/
/*  proporcionado, filtrando por tipos de transacción y sin     			*/
/*  errores.                                                   				*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         				RATIONAL                */
/*  1    25/Ago/2025  Iroute (Wilson Aguirre)   	GPR-6546                */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cadqm_tra_2;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cadqm_tra_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE 
)
BEGIN
    -- Variables
    DECLARE v_indnorcor   VARCHAR(1);
    DECLARE v_inddebcre   VARCHAR(25);
    DECLARE v_codmar       VARCHAR(1);

    -- Obtención de datos de los parametros
    SELECT MAX(CASE WHEN pa_nombre = 'INDNORCOR_NOR'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDDEBCRE_ALL'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'CODMAR_MAST'  THEN pa_valor END)
    INTO v_indnorcor, v_inddebcre, v_codmar
    FROM adq_tc_m_parametros
    WHERE pa_estado = 'A';    

    SELECT COUNT(DISTINCT op_secope)
    FROM DB_TC_ODS_EMI.adq_t_operac_diaria_op
    WHERE op_fecfac >= e_FechaInicio AND op_fecfac <= e_FechaFin
        AND op_codmar = v_codmar
        AND FIND_IN_SET(op_inddebcre, v_inddebcre)
        AND op_indnorcor = v_indnorcor
        AND (op_inderror = '' OR op_inderror IS NULL);
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cadqm_tra_2 TO 'admin'@'%';
