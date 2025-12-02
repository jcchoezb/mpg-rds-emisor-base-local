/****************************************************************************/
/*	Archivo:			pa_mpg_cmast_tremit_2.sp                        	*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cmast_tremit_2                           	*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6546                                      		*/
/*	Disenado por:		Iroute (Wilson Aguirre)			      				*/
/*	Fecha de escritura:	15/Sep/2025		                                   	*/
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
/*	Contar la cantidad de tarjetas activas distintas en la tabla  			*/
/*  emi_t_medio_pago_tarjeta, considerando fechas de envío o última  		*/
/*  entrega, dentro del rango proporcionado y sin estado de recepción.  	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    15/Sep/2025  Iroute (Wilson Aguirre)   GPR-6546               		*/
/*       Creación inicial del procedimiento con filtros y buenas prácticas 	*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cmast_tremit_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cmast_tremit_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cmast_tremit_2(
    IN e_FechaInicio DATE,
    IN e_FechaFin    DATE,
    OUT s_total_tarjetas_activas INT
)
BEGIN
    -- Variables de filtros (declarar primero)
    DECLARE v_codmar     CHAR(1) DEFAULT '2';
    DECLARE v_inddebcre  CHAR(1) DEFAULT '1';

    -- Manejo de errores (después de variables)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET s_total_tarjetas_activas = -1;
    END;

    -- Contar tarjetas distintas dentro del rango
    SELECT COUNT(DISTINCT MP.mp_pan)
    INTO s_total_tarjetas_activas
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_plastico_cuenta PC
        ON MP.mp_codent    = PC.pc_codent
        AND MP.mp_centalta = PC.pc_centalta
        AND MP.mp_cuenta   = PC.pc_cuenta
    WHERE MP.mp_codmar     = v_codmar
        AND MP.mp_inddebcre = v_inddebcre
        AND (
            PC.pc_fecenvest BETWEEN e_FechaInicio AND e_FechaFin
            OR PC.pc_fecultren BETWEEN e_FechaInicio AND e_FechaFin
        )
        AND PC.pc_fecrecest IS NULL;
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cmast_tremit_2 TO 'admin'@'%';

