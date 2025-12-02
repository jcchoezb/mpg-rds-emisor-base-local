/****************************************************************************/
/*	Archivo:			pa_mpg_cemict_tra_2.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cemict_tra_2                           		*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6546                                      		*/
/*	Disenado por:		Iroute (Wilson Aguirre)			      				*/
/*	Fecha de escritura:	12/Sep/2025                                   		*/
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
/*	Contar la cantidad de operaciones distintas en la tabla  				*/
/*  emi_t_operacion_od dentro del rango de fechas proporcionado,			*/
/*  filtrando solo aquellas que sean débitos normales no anulados			*/
/*  ni reversados.										                	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         				RATIONAL                */
/*  1    12/Sep/2025  Iroute (Wilson Aguirre)   	GPR-6546                */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cemict_tra_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cemict_tra_2;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_cemict_tra_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE,
    OUT s_total_operaciones INT
)
BEGIN
    -- Capturador de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error en la ejecución del procedimiento pa_mpg_cemict_tra_2';
    END;

    -- Contar operaciones distintas en el rango de fechas
    SELECT COUNT(DISTINCT OP.op_secope)
    INTO s_total_operaciones
    FROM emi_t_operacion_od OP
    WHERE OP.op_fecfac BETWEEN e_FechaInicio AND e_FechaFin
      AND OP.op_inddebcre = '1'
      AND OP.op_indnorcor = '0'
      AND OP.op_indmovanu = '0'
      AND OP.op_indret = '0';
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cemict_tra_2 TO 'admin'@'%';
