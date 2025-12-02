/****************************************************************************/
/*	Archivo:			pa_mpg_ccostosadiv_vol_2.sp                        	*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_ccostosadiv_vol_2                            */
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6546                                      		*/
/*	Disenado por:		Iroute (Revisor Estándar)			      			*/
/*	Fecha de escritura:	12/Sep/2025                                   		*/
/*	Ult.Referencia:		REF 1                                         		*/
/****************************************************************************/
/*				IMPORTANTE                                    				*/
/*	"Este programa es parte de los paquetes bancarios propiedad de        	*/
/*	BANCO BOLIVARIANO S.A.                                                 	*/
/*	Su uso no autorizado queda expresamente prohibido asi como             	*/
/*	cualquier alteracion o agregado hecho por alguno de sus                	*/
/*	usuarios sin el debido consentimiento por escrito de la                	*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."        	*/
/****************************************************************************/
/*				PROPOSITO:													*/
/*	Calcular la diferencia de valores compensados en la tabla              	*/
/*	adq_t_operac_diaria_oa vs adq_t_operac_diaria_op en el rango           	*/
/*	de fechas proporcionado, filtrando por indicadores de transacción      	*/
/*	y reglas de compensación definidas.                                    	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         				RATIONAL                */
/*  1    12/Sep/2025  Iroute (Revisor Estándar)   	GPR-6546                */
/*       Creación inicial del procedimiento (revisión formal)               */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS pa_mpg_ccostosadiv_vol_2;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mpg_ccostosadiv_vol_2;

DELIMITER $$

CREATE DEFINER=`admin`@`%` PROCEDURE DB_TC_ODS_EMI.pa_mpg_ccostosadiv_vol_2 (
    IN e_FechaInicio DATE, 
    IN e_FechaFin DATE,
    OUT s_diferencia DECIMAL(18,2)
)
BEGIN
    DECLARE v_mensaje TEXT;

    -- Manejo de errores
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Calcular la diferencia y asignar al parámetro de salida
    SELECT
        SUM(
            CASE 
                WHEN OP.op_indnorcor = '1' THEN OA.oa_valorcons
                WHEN OP.op_indnorcor = '0' THEN -OA.oa_valorcons
                ELSE 0
            END
        )
    INTO s_diferencia
    FROM DB_TC_ODS_EMI.adq_t_operac_diaria_op OP
    LEFT JOIN DB_TC_ODS_EMI.adq_t_operac_diaria_oa OA
        ON OA.oa_secope = OP.op_secope
        AND OA.oa_refremori = OP.op_numrefrem
        AND OA.oa_reffacremori = OP.op_numreffacrem
    WHERE OP.op_fecfac BETWEEN e_FechaInicio AND e_FechaFin
        AND OP.op_inddebcre = '1'
        AND COALESCE(OP.op_inderror,'') = ''
        AND OP.op_indnorcor IN ('0', '1')
        AND OP.op_codmar = '17'
        AND OA.oa_indcompensa = '2'
        AND OA.oa_indajena = 'S'
        AND OA.oa_indlocal = '6';
END$$

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mpg_ccostosadiv_vol_2 TO 'admin'@'%';
