

/****************************************************************************/
/*	Archivo:			pa_mpg_cdbtarj.sp                                  */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_cdbtarj                              */
/*	Procesamiento:		BATCH                                         */
/*	Ult.ControlTarea:	GPR-6544                                       */
/*	Disenado por:		Iroute (Luber Torres)                                              */
/*	Fecha de escritura:	25/Ago/2025                                     */
/*	Ult.Referencia:		REF 1                                              */
/****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/****************************************************************************/
/*	PROPOSITO:	Consulta datos detallados de una tarjeta, su cuenta          */
/* asociada y la información del cliente.                                                                            */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Luber Torres)        GPR-6544                        */
/*	     Creación inicial del SP                                                                        */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_cdbtarj;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_cdbtarj;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cdbtarj( -- Nomenclatura: pa_mpg_cdbtarj (Consulta específica, Débito Tarjeta)
    -- Parámetros de entrada (Prefijo e_)
    IN e_tarjeta VARCHAR(20)
)
BEGIN
    -- Declaración de variables
    DECLARE v_mensaje TEXT;

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica del SP
    SELECT
        t.mp_pan AS tarjeta,
        t.mp_calpart,
        t.mp_feccadtar,
        t.mp_indtaremv,
        t.mp_clamon,
        t.mp_fecalta,
        ht.he_est_act AS estado_tarjeta,
        ht.he_fec_camb AS fecha_cambio_estado_tarjeta,
        c.cu_cuenta,
        c.cu_indctaemp,
        c.cu_producto,
        c.cu_subprodu,
        c.cu_codcat,
        hc.he_est_act AS estado_cuenta,
        hc.he_fec_camb AS fecha_cambio_estado_cuenta,
        p.p1_identcli,
        CASE
            WHEN p.p1_tipper = 'F'
                THEN CONCAT(
                    TRIM(IFNULL(pf.p2_nombre,'')), ' ',
                    TRIM(IFNULL(pf.p2_apelli1,'')), ' ',
                    TRIM(IFNULL(pf.p2_apelli2,''))
                )
            WHEN p.p1_tipper = 'J'
                THEN pj.p3_razsoc
        END AS nombre_cliente
    FROM
        emi_t_medio_pago_tarjeta t
    LEFT JOIN
        emi_t_hist_esta_cta_tarj ht
        ON t.mp_pan = ht.he_tarj
        AND ht.he_tip_ent = 1
    LEFT JOIN
        emi_t_cuenta_medio_pago c
        ON t.mp_cuenta = c.cu_cuenta
    LEFT JOIN
        emi_t_hist_esta_cta_tarj hc
        ON t.mp_pan = hc.he_tarj
        AND hc.he_tip_ent = 0
    LEFT JOIN
        emi_t_dato_comun_persona p
        ON c.cu_identcli = p.p1_identcli
    LEFT JOIN
        emi_t_dato_persona_fisica pf
        ON p.p1_identcli = pf.p2_identcli
    LEFT JOIN
        emi_t_dato_persona_juri pj
        ON p.p1_identcli = pj.p3_identcli
    WHERE
        t.mp_pan = e_tarjeta;

END ;;
DELIMITER ;

-- Estructura Obligatoria. (Se corrige el usuario a 'admin'@'%' según el estándar)
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_cdbtarj TO 'admin'@'%';
