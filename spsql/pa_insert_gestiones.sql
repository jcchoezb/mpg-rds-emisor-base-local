use db_tc_ods_emi;


CREATE DEFINER=`admin`@`%` PROCEDURE `pa_insert_gestiones`(
    IN i_tipogestion INT,
    IN i_descripcion VARCHAR(400),
	IN i_canal VARCHAR(5),
    IN i_ejecutivo VARCHAR(30),
    IN i_tarjeta VARCHAR(20),
    IN i_monto DECIMAL(17,2),
    IN i_cuenta VARCHAR(20),
    OUT o_result BOOL
)
BEGIN
    DECLARE v_clave_unica VARCHAR(20);
    DECLARE v_numero_adq INT;
    DECLARE v_secuencia_adq INT;
    DECLARE v_mensaje VARCHAR(255);
    DECLARE v_empresa INT DEFAULT 1;
    DECLARE v_monto Decimal(17,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET o_result = false;
        set v_mensaje = CONCAT('Error al insertar la gestión: ', i_descripcion);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;
    iF(select count(*) from adq_tc_m_catalogos where s_nom_catalogo='TipoGestion' and s_codigo_banco=i_tipogestion) < 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de gestión no existe';
    END IF;
    SET v_clave_unica = CONCAT(
        LEFT(i_tarjeta,6),
        RIGHT(CONCAT('000000000', CAST(i_cuenta AS CHAR(10))),7),
        RIGHT(CONCAT('000', RIGHT(LEFT(i_tarjeta,11),3)),3),
        RIGHT(i_tarjeta,4)
    );
    SET v_monto = coalesce(i_monto,0);
    SELECT 'Inicio del procedimiento', i_cuenta, LENGTH(i_cuenta);

    SELECT COALESCE(MAX(ge_numero), 0) + 1 INTO v_numero_adq FROM adq_t_gestiones_bb;
    SELECT COALESCE(MAX(ge_secuencia), 0) + 1 INTO v_secuencia_adq FROM adq_t_gestiones_bb;

    START TRANSACTION;

    INSERT INTO adq_t_gestiones_bb (
        ge_empresa, ge_feproc, ge_numero, ge_secuencia, ge_fenaci,
        ge_tipogestion, ge_descripcion, ge_ejecutivo, ge_tarjeta,
        ge_clave_unica, ge_cuenta, ge_canal,ge_monto
    ) VALUES (
        v_empresa, NOW(), v_numero_adq, v_secuencia_adq, NOW(),
        i_tipogestion, i_descripcion, i_ejecutivo, i_tarjeta,
        v_clave_unica, i_cuenta, i_canal,v_monto
    );
    COMMIT;

    SET o_result = true;
    SET v_mensaje = CONCAT('Gestión insertada correctamente: ', i_descripcion);
    SELECT o_result as codigoError,v_mensaje AS mensaje;
END