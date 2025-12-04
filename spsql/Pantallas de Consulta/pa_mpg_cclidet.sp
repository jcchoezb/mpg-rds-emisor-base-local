/****************************************************************************/
/*	Archivo:			pa_mpg_cclidet.sp                                    */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_cclidet                              */
/*	Procesamiento:		BATCH                                         */
/*	Ult.ControlTarea:	GPR-6544                                       */
/*	Disenado por:		Iroute (Danny Lopez)                                              */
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
/*	PROPOSITO:	Consulta los detalles básicos del cliente, la cuenta y        */
/* el estado asociado a un número de tarjeta (PAN).                                                                                  */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Danny Lopez)        GPR-6544                        */
/*	     Creación inicial del SP                                                                            */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_cclidet;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_cclidet;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cclidet( -- Nomenclatura: pa_mpg_cclidet (Consulta, Cliente, Detalle)
  -- Parámetros de entrada (Prefijo e_)
  IN e_pan_tarjeta VARCHAR(22)
)
BEGIN
  -- Declaración de variables (v_mensaje usa TEXT según el estándar)
  DECLARE v_mensaje TEXT;

  /* Handler de errores inesperados */
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
  END;

  /* Validaciones */
  IF e_pan_tarjeta IS NULL OR CHAR_LENGTH(TRIM(e_pan_tarjeta)) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PAN inválido (nulo o vacío).';
  END IF;

  -- Lógica principal del SP: Consulta de detalles del cliente y cuenta
  SELECT
      mpt.mp_pan                                            AS nueva_tarjeta,
      p1.p1_identcli                                        AS codigo_cliente,
      COALESCE(p1.p1_numdoc, ce.en_ced_ruc)                 AS identificacion,
      p1.p1_indvip                                          AS vip,
      p1.p1_tipclien                                        AS tipo_cliente,
      CASE WHEN p1.p1_tipclien = 'J'
           THEN p3.p3_razsoc
           ELSE TRIM(CONCAT_WS(' ', p2.p2_nombre, p2.p2_apelli1, p2.p2_apelli2))
      END                                                   AS cliente,
      p2.p2_sexper                                          AS sexo_codigo,
      CASE p2.p2_sexper WHEN 'F' THEN 'Femenino'
                        WHEN 'M' THEN 'Masculino'
                        ELSE NULL END                       AS sexo_descripcion,
      p2.p2_indestciv                                       AS estado_civil_codigo,
      r3.r3_impventas                                       AS nivel_venta,
      p3.p3_numemplea                                       AS numero_empleados,
      pc.pc_condest                                         AS tipo_diseno_plastico_codigo,
      cu.cu_indtipocto                                      AS cuenta_vinculada,
      cu.cu_centalta                                        AS oficina,
      mbb.ma_ciclo_factura                                  AS ciclo_facturacion,
      cu.cu_forpago                                         AS forma_cobro,
      mpt.mp_ctacargo                                       AS numero_cuenta,
      COALESCE(mbb.ma_co_ejec_cta, ce.en_oficial)           AS ejecutivo_cuenta,
      h.he_est_act                                          AS estado_cuenta_codigo,
      h.he_fec_camb                                         AS ultima_fecha_cambio,
      h.he_usr_ing                                          AS usuario
  FROM
      emi_t_medio_pago_tarjeta mpt
  LEFT JOIN
      emi_t_dato_comun_persona p1
      ON p1.p1_identcli = mpt.mp_identcli
  LEFT JOIN
      emi_t_dato_persona_fisica p2
      ON p2.p2_identcli = p1.p1_identcli
  LEFT JOIN
      emi_t_dato_persona_juri p3
      ON p3.p3_identcli = p1.p1_identcli
  LEFT JOIN
      emi_t_cuenta_medio_pago cu
      ON cu.cu_cuenta = mpt.mp_cuenta
  LEFT JOIN
      emi_t_plastico_cuenta pc
      ON pc.pc_cuenta = mpt.mp_cuenta
  LEFT JOIN
      tc_maestro_bb mbb
      ON mbb.ma_c_nta = CAST(mpt.mp_cuenta AS SIGNED)
  LEFT JOIN
      cl_ente ce
      ON ce.en_ente = CAST(p1.p1_identcli AS SIGNED)
  LEFT JOIN
      emi_t_cliente_socioecono r3
      ON r3.r3_identcli = p1.p1_identcli
  LEFT JOIN
      emi_t_hist_esta_cta_tarj h
      ON h.he_cta_tarj = mpt.mp_cuenta
  LEFT JOIN
      emi_t_hist_esta_cta_tarj hn
      ON hn.he_cta_tarj = h.he_cta_tarj
      AND hn.he_fec_camb > h.he_fec_camb
  WHERE
      mpt.mp_pan = e_pan_tarjeta
      AND hn.he_cta_tarj IS NULL; -- Filtra para obtener solo el último estado
END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_cclidet TO 'admin'@'%';