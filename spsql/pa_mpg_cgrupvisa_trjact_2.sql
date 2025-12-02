/****************************************************************************/
/*	Archivo:			pa_mpg_cgrupvisa_trjact_2.sp                    	*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cgrupvisa_trjact_2                      		*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6546                                      		*/
/*	Disenado por:		Iroute (Wilson Aguirre)			      				*/
/*	Fecha de escritura:	15/Sep/2025                                   		*/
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
/*	Contar la cantidad de tarjetas Visa activas (distintos mp_pan) en la	*/
/*	tabla emi_t_medio_pago_tarjeta dentro del rango de fechas				*/
/*	proporcionado, filtrando por tipos de transacción y cuentas activas.	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    15/Sep/2025  Iroute (Wilson Aguirre)   GPR-6546                    */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cgrupvisa_trjact_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cgrupvisa_trjact_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_cgrupvisa_trjact_2 (
    IN  e_FechaInicio DATE, 
    IN  e_FechaFin DATE,
    OUT s_total_tarjetas_activas INT
)
BEGIN
    SELECT COUNT(DISTINCT MP.mp_pan)
    INTO s_total_tarjetas_activas
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent   = CU.cu_codent
       AND MP.mp_centalta = CU.cu_centalta
       AND MP.mp_cuenta   = CU.cu_cuenta
    WHERE MP.mp_codmar = '1'
      AND MP.mp_fecalta <= e_FechaFin
      AND MP.mp_feccadtar >= e_FechaInicio
      AND MP.mp_inddebcre IN ('1', '4', '5', '6')
      AND CU.cu_codestcta = '00'
      AND CU.cu_indsitcta = '0';
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cgrupvisa_trjact_2 TO 'admin'@'%';
