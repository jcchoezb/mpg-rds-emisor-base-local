/****************************************************************************/
/*	Archivo:			pa_mpg_cadqop_pagest_2.sp                        	*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cadqop_pagest_2                           	*/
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
/*	Contar la cantidad de registros en la tabla 							*/
/*	adq_tc_t_pag_comercio_fa dentro del rango de fechas          			*/
/*	proporcionado, filtrando por indicadores de débito/credito y 			*/
/*	por normal/corr (pg_inddebcre = '1' y pg_indnorcor = '0').      		*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    25/Ago/2025  Iroute (Wilson Aguirre)   GPR-6546                    */
/*       Creación inicial del procedimiento                            		*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

-- OBLIGATORIO: ambos DROP (sin y con calificado por BD)
DROP PROCEDURE IF EXISTS pa_mpg_cadqop_pagest_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_cadqop_pagest_2;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_cadqop_pagest_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE,
    OUT s_total INT
)
BEGIN
    -- Variable para manejo de errores
    DECLARE v_mensaje VARCHAR(500);

    -- Handler para capturar cualquier excepción SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Asignación del conteo a parámetro de salida
    SELECT COUNT(1)
    INTO s_total
    FROM DB_TC_ODS_EMI.adq_tc_t_pag_comercio_fa
    WHERE pg_fecpago BETWEEN e_FechaInicio AND e_FechaFin
        AND pg_inddebcre = '1'
        AND pg_indnorcor = '0';

END$$
DELIMITER ;

-- Otorgar permisos de ejecución
GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cadqop_pagest_2 TO 'admin'@'%';