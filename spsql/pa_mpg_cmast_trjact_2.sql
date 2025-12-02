/****************************************************************************/
/*	Archivo:			pa_mpg_cmast_trjact_2.sp                        	*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cmast_trjact_2                           	*/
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
/*	Contar la cantidad de tarjetas activas dentro de un rango de fechas		*/
/*	y según el estado de cuenta de la CUENTA y la actividad del plástico.	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    25/Ago/2025  Iroute (Wilson Aguirre)   GPR-6546                    */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cmast_trjact_2;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cmast_trjact_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE,
    OUT s_total_tarjetas INT
)
BEGIN
    -- 1. Declaración de variables
    DECLARE v_codmar CHAR(1) DEFAULT '2';
    DECLARE v_estcta CHAR(2) DEFAULT '00';

    -- 2. Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET s_total_tarjetas = -1;
    END;

    -- 3. Contar tarjetas activas dentro del rango
    SELECT COUNT(DISTINCT MP.mp_pan)
    INTO s_total_tarjetas
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_plastico_cuenta PC
        ON MP.mp_codent    = PC.pc_codent
        AND MP.mp_centalta = PC.pc_centalta
        AND MP.mp_cuenta   = PC.pc_cuenta
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent    = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta   = CU.cu_cuenta
    WHERE MP.mp_codmar        = v_codmar
        AND PC.pc_fecacuser BETWEEN e_FechaInicio AND e_FechaFin
        AND CU.cu_indsitcta   = v_estcta;
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cmast_trjact_2 TO 'admin'@'%';

