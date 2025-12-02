/****************************************************************************/
/*	Archivo:			pa_mpg_ccosttr_tra_3.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_ccosttr_tra_3                           		*/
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
/*	Obtener la cantidad de operaciones distintas (op_secope) en la tabla   	*/
/*  emi_t_operacion_od dentro del rango de fechas y filtradas por BIN,   	*/
/*  tipos de transacción y condiciones de negocio.                       	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         				RATIONAL                */
/*  1    12/Sep/2025  Iroute (Wilson Aguirre)   	GPR-6546                */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_ccosttr_tra_3;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_ccosttr_tra_3;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_ccosttr_tra_3 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE,
    IN e_bin VARCHAR(6),
    OUT s_total_operaciones INT
)
BEGIN
    -- Manejo de errores
    DECLARE v_mensaje TEXT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Calcular total de operaciones
    SELECT COUNT(DISTINCT op_secope)
    INTO s_total_operaciones
    FROM DB_TC_ODS_EMI.emi_t_operacion_od
    WHERE op_fecfac BETWEEN e_FechaInicio AND e_FechaFin
      AND LEFT(op_pan, 6) = e_bin
      AND op_tipofac IN ('202', '303', '333', '211', '212', '213', '214', '215')
      AND op_indnorcor = '0'
      AND op_indmovanu = '0'
      AND op_indret = '0'
      AND op_inddebcre = '1';
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_ccosttr_tra_3 TO 'admin'@'%';
