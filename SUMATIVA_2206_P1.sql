-- 1) Bind variable
VAR B_FECHA_PROCESO VARCHAR2(10);
EXEC :B_FECHA_PROCESO := TO_CHAR(TRUNC(SYSDATE), 'DD/MM/YYYY');
PRINT B_FECHA_PROCESO;

-- 2) Bloque PL/SQL
DECLARE
  v_fecha_proceso DATE := TO_DATE(:B_FECHA_PROCESO, 'DD/MM/YYYY');

  /* Variables %TYPE */
  v_id_emp         EMPLEADO.ID_EMP%TYPE;
  v_numrun         EMPLEADO.NUMRUN_EMP%TYPE;
  v_dv             EMPLEADO.DVRUN_EMP%TYPE;
  v_pnombre        EMPLEADO.PNOMBRE_EMP%TYPE;
  v_snombre        EMPLEADO.SNOMBRE_EMP%TYPE;
  v_appaterno      EMPLEADO.APPATERNO_EMP%TYPE;
  v_apmaterno      EMPLEADO.APMATERNO_EMP%TYPE;
  v_fecha_nac      EMPLEADO.FECHA_NAC%TYPE;
  v_fecha_contrato EMPLEADO.FECHA_CONTRATO%TYPE;
  v_sueldo_base    EMPLEADO.SUELDO_BASE%TYPE;
  v_estado_civil   ESTADO_CIVIL.NOMBRE_ESTADO_CIVIL%TYPE;

  v_nombre_empleado VARCHAR2(60);
  v_nombre_usuario  VARCHAR2(20);
  v_clave_usuario   VARCHAR2(20);

  v_annos_trab     NUMBER(3);
  v_total_emps     NUMBER;
  v_iteraciones    NUMBER := 0;

  v_run_str         VARCHAR2(20);
  v_tercer_dig_run  VARCHAR2(1);
  v_ano_nac_mas2    NUMBER(6);
  v_ult3_sueldo_adj NUMBER(6);
  v_ult3_sueldo_txt VARCHAR2(3);
  v_letras_ap       VARCHAR2(2);

BEGIN
  -- SQL: truncar tabla para re-ejecutar el proceso
  EXECUTE IMMEDIATE 'TRUNCATE TABLE USUARIO_CLAVE';

  SELECT COUNT(*)
    INTO v_total_emps
    FROM EMPLEADO
   WHERE ID_EMP BETWEEN 100 AND 320;

  -- Iteración de empleados
  FOR r IN (
    SELECT  e.id_emp, e.numrun_emp, e.dvrun_emp, e.pnombre_emp, e.snombre_emp,
            e.appaterno_emp, e.apmaterno_emp, e.fecha_nac, e.fecha_contrato,
            e.sueldo_base, ec.nombre_estado_civil
      FROM EMPLEADO e
      JOIN ESTADO_CIVIL ec ON ec.id_estado_civil = e.id_estado_civil
     WHERE e.id_emp BETWEEN 100 AND 320
     ORDER BY e.id_emp
  ) LOOP

    v_iteraciones := v_iteraciones + 1;

    v_id_emp         := r.id_emp;
    v_numrun         := r.numrun_emp;
    v_dv             := r.dvrun_emp;
    v_pnombre        := r.pnombre_emp;
    v_snombre        := r.snombre_emp;
    v_appaterno      := r.appaterno_emp;
    v_apmaterno      := r.apmaterno_emp;
    v_fecha_nac      := r.fecha_nac;
    v_fecha_contrato := r.fecha_contrato;
    v_sueldo_base    := r.sueldo_base;
    v_estado_civil   := r.nombre_estado_civil;

    v_nombre_empleado :=
      UPPER(TRIM(v_pnombre || ' ' || NVL(v_snombre,'') || ' ' || v_appaterno || ' ' || NVL(v_apmaterno,'')));

    -- anios trabajados
    v_annos_trab := TRUNC(MONTHS_BETWEEN(v_fecha_proceso, v_fecha_contrato) / 12);

    v_nombre_usuario :=
      LOWER(SUBSTR(v_estado_civil, 1, 1)) ||
      UPPER(SUBSTR(v_pnombre, 1, 3)) ||
      TO_CHAR(LENGTH(v_pnombre)) ||
      '*' ||
      TO_CHAR(MOD(v_sueldo_base, 10)) ||
      v_dv ||
      TO_CHAR(v_annos_trab) ||
      CASE WHEN v_annos_trab < 10 THEN 'X' ELSE '' END;

    v_run_str := LPAD(v_numrun, 8, '0');
    v_tercer_dig_run := SUBSTR(v_run_str, 3, 1);
    v_ano_nac_mas2 := EXTRACT(YEAR FROM v_fecha_nac) + 2;

    v_ult3_sueldo_adj := MOD(v_sueldo_base, 1000) - 1;
    IF v_ult3_sueldo_adj < 0 THEN v_ult3_sueldo_adj := 0; END IF;
    v_ult3_sueldo_txt := LPAD(v_ult3_sueldo_adj, 3, '0');

    -- letras apellido paterno según estado civil
    IF UPPER(v_estado_civil) LIKE '%CASAD%' OR UPPER(v_estado_civil) LIKE '%UNION%' THEN
      v_letras_ap := LOWER(SUBSTR(v_appaterno, 1, 2));
    ELSIF UPPER(v_estado_civil) LIKE '%DIVOR%' OR UPPER(v_estado_civil) LIKE '%SOLTER%' THEN
      v_letras_ap := LOWER(SUBSTR(v_appaterno, 1, 1) || SUBSTR(v_appaterno, -1, 1));
    ELSIF UPPER(v_estado_civil) LIKE '%VIUD%' THEN
      v_letras_ap := LOWER(SUBSTR(v_appaterno, -3, 1) || SUBSTR(v_appaterno, -2, 1));
    ELSIF UPPER(v_estado_civil) LIKE '%SEPAR%' THEN
      v_letras_ap := LOWER(SUBSTR(v_appaterno, -2, 2));
    ELSE
      v_letras_ap := LOWER(SUBSTR(v_appaterno, 1, 2));
    END IF;

    v_clave_usuario :=
      v_tercer_dig_run ||
      TO_CHAR(v_ano_nac_mas2) ||
      v_ult3_sueldo_txt ||
      v_letras_ap ||
      TO_CHAR(v_id_emp) ||
      TO_CHAR(v_fecha_proceso, 'MMYYYY');

    INSERT INTO USUARIO_CLAVE
      (id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
    VALUES
      (v_id_emp, v_numrun, v_dv, v_nombre_empleado, v_nombre_usuario, v_clave_usuario);

  END LOOP;

  -- Confirmación
  IF v_iteraciones = v_total_emps THEN
    COMMIT;
  ELSE
    ROLLBACK;
    RAISE_APPLICATION_ERROR(-20001,
      'No se procesaron todos los empleados. Iteraciones='||v_iteraciones||' Total='||v_total_emps);
  END IF;

END;
/

-- CONSULTA VERIFICACION
SELECT *
FROM USUARIO_CLAVE
ORDER BY id_emp;