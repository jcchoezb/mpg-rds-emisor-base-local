/****************************************************************************/
/*	Archivo:			pa_mpg_cnctc15adim_vol_2.sp                        	*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_cnctc15adim_vol_2                           	*/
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
/*	Calcular la diferencia de valores en la tabla adq_t_operac_diaria_op   	*/
/*	entre las fechas indicadas, aplicando filtros de operación y OA,       	*/
/*	con manejo de errores adecuado.                                         */
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         			RATIONAL                    */
/*  1    25/Ago/2025  Iroute (Wilson Aguirre)   GPR-6546                    */
/*       Creación inicial del procedimiento con manejo de errores          	*/
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_cnctc15adim_vol_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cnctc15adim_vol_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE,
    OUT s_total_diferencia DECIMAL(18,2)
)
BEGIN
    -- Variable para capturar mensaje de error
    DECLARE v_mensaje_error VARCHAR(255);

    -- Manejo de errores capturando el mensaje real
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje_error = MESSAGE_TEXT;
        SELECT -1 INTO s_total_diferencia;
        -- Alternativa: devolver mensaje real al cliente
        -- SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje_error;
    END;

    -- Inicializar variable de salida usando SELECT
    SELECT 0 INTO s_total_diferencia;

    -- Cálculo de la diferencia de valores
    SELECT
        SUM(
            CASE 
                WHEN OP.op_indnorcor = '1' THEN OA.oa_valorcons
                WHEN OP.op_indnorcor = '0' THEN -OA.oa_valorcons
                ELSE 0
            END
        ) INTO s_total_diferencia
    FROM DB_TC_ODS_EMI.adq_t_operac_diaria_op OP
    LEFT JOIN DB_TC_ODS_EMI.adq_t_operac_diaria_oa OA
        ON OA.oa_secope = OP.op_secope
        AND OA.oa_refremori = OP.op_numrefrem
        AND OA.oa_reffacremori = OP.op_numreffacrem
    WHERE OP.op_fecfac BETWEEN e_FechaInicio AND e_FechaFin
        AND OP.op_inddebcre = '1'
        AND (OP.op_inderror = '' OR OP.op_inderror IS NULL)
        AND OP.op_indnorcor IN ('0', '1')
        AND OP.op_codmar = '2'
        AND OA.oa_indcompensa = '2'
        AND OA.oa_indajena = 'S'
        AND OA.oa_indlocal = '6'
        AND OA.oa_tipocred = '1';
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_cnctc15adim_vol_2 TO 'admin'@'%';

