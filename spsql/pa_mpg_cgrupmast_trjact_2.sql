/****************************************************************************/
/*	Archivo:			pa_mpg_cgrupmast_trjact_2.sp                     	*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cgrupmast_trjact_2                           */
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6547                                      		*/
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
/*	Contar la cantidad de mp_pan distintos en la tabla emi_t_medio_pago_	*/
/*  tarjeta dentro del rango de fechas proporcionado, considerando solo   	*/
/*  ciertas condiciones de la cuenta y del medio de pago.                 	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    15/Sep/2025  Iroute (Wilson Aguirre)   	GPR-6547                */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS pa_mpg_cgrupmast_trjact_2;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cgrupmast_trjact_2 (
    IN  e_FechaInicio DATE,
    IN  e_FechaFin    DATE,
    OUT total_tarjetas_activas BIGINT
)
BEGIN
    DECLARE v_codmar      VARCHAR(2);
    DECLARE v_codestcta   VARCHAR(2);
    DECLARE v_indsitcta   VARCHAR(1);
    DECLARE v_inddebcre   VARCHAR(25);

    -- Validaciones de entrada
    IF e_FechaInicio IS NULL OR e_FechaFin IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: e_FechaInicio y e_FechaFin no pueden ser NULL';
    END IF;

    IF e_FechaInicio > e_FechaFin THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Error: La fecha de inicio no puede ser mayor a la fecha fin';
    END IF;

    SELECT MAX(CASE WHEN pa_nombre = 'CODMAR_MAST'     THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'CODESTCTA_OPE'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDSITCTA_ACT'  THEN pa_valor END),
           MAX(CASE WHEN pa_nombre = 'INDDEBCRE_ALL'  THEN pa_valor END)
    INTO v_codmar, v_codestcta, v_indsitcta, v_inddebcre
    FROM adq_tc_m_parametros;

    -- Asignación del conteo a la variable OUT
    SELECT COUNT(DISTINCT MP.mp_pan)
    INTO total_tarjetas_activas
    FROM emi_t_medio_pago_tarjeta MP
    INNER JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent    = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta   = CU.cu_cuenta
        AND CU.cu_codestcta = v_codestcta
        AND CU.cu_indsitcta = v_indsitcta
    WHERE MP.mp_codmar = v_codmar
      AND MP.mp_fecalta   <= e_FechaFin
      AND MP.mp_feccadtar >= e_FechaInicio
      AND FIND_IN_SET(MP.mp_inddebcre, v_inddebcre);
END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cgrupmast_trjact_2 TO 'admin'@'%';