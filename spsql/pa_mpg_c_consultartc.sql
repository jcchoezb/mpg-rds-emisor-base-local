/****************************************************************************/
/*	Archivo:			pa_mpg_c_consultartc.sp                        		*/
/*	Motor de Base:		MYSQL	                                         	*/
/*	Base de datos:		DB_TC_ODS_EMI	                                 	*/
/*	Aplicacion:			Migración CREDIMATIC                          		*/
/*	Servidor: 			AWS                                           		*/
/*	Stored procedure:	pa_mpg_c_consultartc                           		*/
/*	Procesamiento:		BATCH                                         		*/
/*	Ult.ControlTarea:	GPR-6518                                      		*/
/*	Disenado por:		Iroute (Stalin Consuegra)			      			*/
/*	Fecha de escritura:	29/Sep/2025                                   		*/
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
/*	Consultar la información de una tarjeta de medio de pago a partir del 	*/
/*	PAN, retornando datos asociados a la cuenta, plásticos, líneas y BIN.  	*/
/****************************************************************************/
/*  MODIFICACIONES:                                                         */
/****************************************************************************/
/*  REF  FECHA        AUTOR         					RATIONAL            */
/*  1    29/Sep/2025  Iroute (Stalin Consuegra)   		GPR-6518			*/
/*		 Creación inicial del subroyecto								    */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_consultartc`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_consultartc`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_consultartc`(
	IN e_pan VARCHAR(22),
	IN e_value VARCHAR(1),
	OUT s_cuenta VARCHAR(12),
	OUT s_centalta CHAR(4),
	OUT s_indtipt INT,
	OUT s_codmar INT,
	OUT s_clamon INT,
	OUT s_condest CHAR(3),
	OUT s_codmarnue VARCHAR(2),
	OUT s_indtiptnue VARCHAR(2),
	OUT s_tipolin VARCHAR(12),
	OUT s_limcrelin1 DOUBLE,
	OUT s_linref INT
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_sqlstate CHAR(5) DEFAULT '00000';
    DECLARE v_errno INT DEFAULT 0;
    DECLARE v_msg TEXT;
    DECLARE v_full_msg TEXT;

	-- Handler para cualquier error SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_sqlstate = RETURNED_SQLSTATE,
            v_errno = MYSQL_ERRNO,
            v_msg = MESSAGE_TEXT;
 
        SET v_full_msg = CONCAT('Error en pa_mpg_c_consultartc: ', v_msg);
 
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_full_msg,
                MYSQL_ERRNO = v_errno;
    END;

    SELECT COUNT(1)
    INTO v_existe
    FROM emi_t_medio_pago_tarjeta mp
    WHERE mp.mp_pan = e_pan;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No existen registros para el PAN proporcionado';
    END IF;
    
	IF e_value = 'S' THEN
		SELECT
			mp.mp_cuenta,
			mp.mp_centalta,
			mp.mp_indtipt,
			mp.mp_codmar,
			mp.mp_clamon,
			pc.pc_condest,
			bn.bp_marca,
			bn.bp_tipo_tarjeta,
			dr.dr_tipolin,
			li.li_limcrelin1,
			li.li_linref
		INTO
			s_cuenta,
			s_centalta,
			s_indtipt,
			s_codmar,
			s_clamon,
			s_condest,
			s_codmarnue,
			s_indtiptnue,
			s_tipolin,
			s_limcrelin1,
			s_linref 
		FROM emi_t_medio_pago_tarjeta mp
		LEFT JOIN emi_t_plastico_cuenta pc
			ON mp.mp_cuenta = pc.pc_cuenta
		LEFT JOIN emi_t_desg_x_lin_ult_reci dr
			ON mp.mp_cuenta = dr.dr_cuenta
		LEFT JOIN emi_t_linea_asoc_cuenta li
			ON mp.mp_cuenta = li.li_cuenta
		LEFT JOIN adq_tc_c_bin_propio bn
			ON bn.bp_s_num_bin = SUBSTRING(e_pan, 1, 6)
		WHERE mp.mp_pan = e_pan
        LIMIT 1;
	ELSE
		SELECT
			mp.mp_cuenta,
			mp.mp_centalta,
			NULL,
			NULL,
			mp.mp_clamon,
			NULL,
			NULL,
			NULL,
			dr.dr_tipolin,
			li.li_limcrelin1,
			li.li_linref
		INTO
			s_cuenta,
			s_centalta,
			s_indtipt,
			s_codmar,
			s_clamon,
			s_condest,
			s_codmarnue,
			s_indtiptnue,
			s_tipolin,
			s_limcrelin1,
			s_linref
		FROM emi_t_medio_pago_tarjeta mp
		LEFT JOIN emi_t_plastico_cuenta pc
			ON mp.mp_cuenta = pc.pc_cuenta
		LEFT JOIN emi_t_desg_x_lin_ult_reci dr
			ON mp.mp_cuenta = dr.dr_cuenta
		LEFT JOIN emi_t_linea_asoc_cuenta li
			ON mp.mp_cuenta = li.li_cuenta
		LEFT JOIN adq_tc_c_bin_propio bn
			ON bn.bp_s_num_bin = SUBSTRING(e_pan, 1, 6)
		WHERE mp.mp_pan = e_pan
		LIMIT 1;
	END IF;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE `pa_mpg_c_consultartc` TO 'admin'@'%';
