/****************************************************************************/
/*	Archivo:			pa_mpg_cmast_tra_2.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cmast_tra_2                           		*/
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
/*	Contar la cantidad de op_secope distintos en la tabla 					*/
/*  emi_t_operacion_od dentro del rango de fechas proporcionado,  			*/
/*  filtrando por tipos de factura y condiciones de tarjeta activas.    	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         				RATIONAL                */
/*  1    15/Sep/2025  Iroute (Wilson Aguirre)   	GPR-6546               	*/
/*       Creación del procedimiento con variables de filtro y salida      	*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cmast_tra_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cmast_tra_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cmast_tra_2(
    IN  e_FechaInicio DATE,
    IN  e_FechaFin    DATE,
    OUT s_total_tarj_act INT
)
BEGIN
    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN
        SET s_total_tarj_act = -1;
    END;

    -- Variables de filtros
    DECLARE v_indnorcor CHAR(1) DEFAULT '0';
    DECLARE v_indmovanu CHAR(1) DEFAULT '0';
    DECLARE v_indret    CHAR(1) DEFAULT '0';
    DECLARE v_inddebcre CHAR(1) DEFAULT '1';
    DECLARE v_codmar    CHAR(1) DEFAULT '2';

    -- Contar tarjetas activas
    SELECT COUNT(DISTINCT OP.op_secope)
    INTO s_total_tarj_act
    FROM emi_t_operacion_od OP
    LEFT JOIN emi_t_medio_pago_tarjeta MP
        ON MP.mp_codent = OP.OP_codent
        AND MP.mp_cuenta = OP.OP_cuenta
        AND MP.mp_pan = OP.OP_pan
    WHERE OP.op_fecfac BETWEEN e_FechaInicio AND e_FechaFin
        AND OP.op_tipofac IN ('202', '303', '333', '211', '212', '213', '214', '215')
        AND OP.op_indnorcor = v_indnorcor
        AND OP.op_indmovanu = v_indmovanu
        AND OP.op_indret    = v_indret
        AND OP.op_inddebcre = v_inddebcre
        AND MP.mp_codmar    = v_codmar;
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cmast_tra_2 TO 'admin'@'%';
