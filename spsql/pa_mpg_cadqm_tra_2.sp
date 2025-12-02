/****************************************************************************/
/*	Archivo:			pa_mpg_cadqm_tra_2.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cadqm_tra_2                           		*/
/*	Procesamiento:		BATCH 	                                        	*/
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
/*  proporcionado, filtrando por marca y tipos de transacción, 				*/
/*  sin errores.                                                   			*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    25/Ago/2025  Iroute (Wilson Aguirre)   GPR-6546                    */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cadqm_tra_2;

DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cadqm_tra_2;


DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cadqm_tra_2 (
    IN e_fecha_inicio DATE,
    IN e_fecha_fin DATE,
    OUT s_total_operaciones INT
)
BEGIN
    DECLARE v_mensaje VARCHAR(500);

    -- Handler de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Validación de fechas
    IF e_fecha_inicio > e_fecha_fin THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha inicio no puede ser mayor a la fecha fin';
    END IF;

    -- Consulta principal
    SELECT COUNT(DISTINCT op_secope)
    INTO s_total_operaciones
    FROM adq_t_operac_diaria_op
    WHERE op_fecfac >= e_fecha_inicio
      AND op_fecfac < DATE_ADD(e_fecha_fin, INTERVAL 1 DAY)  -- incluir todo el día final
      AND op_codmar = 2                                        -- tipo NUMERIC, evitar string
      AND op_inddebcre IN (1,4,5,6)                            -- tipo NUMERIC, evitar string
      AND op_indnorcor = 0
      AND (op_inderror IS NULL OR op_inderror = '');           -- consistencia con valores nulos
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cadqm_tra_2 TO 'admin'@'%';
