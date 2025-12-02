/****************************************************************************/
/*	Archivo:			pa_mpg_cadqupi_tra_2.sp                             */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		DB_TC_ODS_EMI                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_cadqupi_tra_2                                */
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
/*	Contar la cantidad de op_secope distintos en la tabla                 	*/
/*  adq_t_operac_diaria_op dentro del rango de fechas proporcionado,     	*/
/*  filtrando por marca, tipo de transacción y sin errores, devolviendo  	*/
/*  el resultado como variable de salida.                                 	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                       	*/
/****************************************************************************/
/*  REF  FECHA        AUTOR                 	RATIONAL                    */
/*  1    11/Sep/2025  Iroute (Wilson Aguirre)  GPR-6546                   	*/
/*       Creación inicial del procedimiento                                 */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cadqupi_tra_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cadqupi_tra_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_cadqupi_tra_2 (
    IN e_FechaInicio DATE,
    IN e_FechaFin DATE,
    OUT s_total_op INT
)
BEGIN
    DECLARE v_mensaje VARCHAR(1024);

    -- Manejo de errores con SIGNAL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Contar operaciones distintas y asignar a variable de salida
    SELECT COUNT(DISTINCT op_secope)
    INTO s_total_op
    FROM DB_TC_ODS_EMI.adq_t_operac_diaria_op
    WHERE op_fecfac BETWEEN e_FechaInicio AND e_FechaFin
        AND op_codmar = '17'
        AND op_inddebcre IN ('1', '4', '5', '6')
        AND op_indnorcor = '0'
        AND (op_inderror = '' OR op_inderror IS NULL);
END $$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cadqupi_tra_2 TO 'admin'@'%';
