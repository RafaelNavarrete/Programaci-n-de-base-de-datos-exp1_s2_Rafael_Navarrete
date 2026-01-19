-- =====================================================
-- Programacion Base de Datos, SEMANA 2 SUMATIVA - USUARIOCLAVE TRUCK RENTAL
-- Genera usuarios/claves empleados 
-- =====================================================

-- BIND fecha (como CHAR)
VAR b_fecha_proceso VARCHAR2(10);
EXEC :b_fecha_proceso := TO_CHAR(SYSDATE,'DD-MM-YYYY');

SET SERVEROUTPUT ON SIZE UNLIMITED;

DECLARE
    -- %TYPE EMPLEADO - Uso %TYPE para coincidir tipos de tabla empleado
    v_id     empleado.id_emp%TYPE;
    v_run    empleado.numrun_emp%TYPE;
    v_dv     empleado.dvrun_emp%TYPE;
    v_nom    empleado.pnombre_emp%TYPE;
    v_ape    empleado.appaterno_emp%TYPE;
    v_apm    empleado.apmaterno_emp%TYPE;
    v_sueldo empleado.sueldo_base%TYPE;
    v_fnac   empleado.fecha_nac%TYPE;
    v_fcont  empleado.fecha_contrato%TYPE;
    v_ec     estado_civil.nombre_estado_civil%TYPE;

    -- %TYPE DESTINO - Para columnas de usuario_clave
    v_user usuario_clave.nombre_usuario%TYPE;
    v_pass usuario_clave.clave_usuario%TYPE;
    
    -- VARIABLES AUXILIARES - Para cálculos temporales
    v_fecha  DATE;
    v_anios  NUMBER(3);
    v_letras VARCHAR2(2);
    v_total  NUMBER;
    v_ok     NUMBER := 0;
  
      -- Cursor implícito eficiente
    CURSOR c IS
    SELECT e.id_emp, e.numrun_emp, e.dvrun_emp, e.pnombre_emp, e.appaterno_emp, e.apmaterno_emp,e.sueldo_base, e.fecha_nac, e.fecha_contrato, ec.nombre_estado_civil
    FROM empleado e
    JOIN estado_civil ec ON ec.id_estado_civil = e.id_estado_civil
    WHERE e.id_emp BETWEEN 100 AND 320
    ORDER BY e.id_emp;

BEGIN
    -- Sentencia PL/SQL 1: Convierto fecha bind a DATE para cálculos
    v_fecha := TO_DATE(:b_fecha_proceso,'DD-MM-YYYY');

    -- Sentencia SQL 1: Limpio tabla usuario_clave para poder re-ejecutar script
    EXECUTE IMMEDIATE 'TRUNCATE TABLE usuario_clave';

    -- Sentencia SQL 2: Cuento total empleados esperados (para validar COMMIT)
    SELECT COUNT(*) INTO v_total
    FROM empleado
    WHERE id_emp BETWEEN 100 AND 320;

    -- CICLO FOR - Proceso cada empleado del cursor
    FOR r IN c LOOP
        -- Asigno valores del registro a variables locales
        v_id := r.id_emp; v_run := r.numrun_emp; v_dv := r.dvrun_emp;
        v_nom := r.pnombre_emp; v_ape := r.appaterno_emp; v_apm := r.apmaterno_emp;
        v_sueldo := r.sueldo_base; v_fnac := r.fecha_nac; v_fcont := r.fecha_contrato; v_ec := r.nombre_estado_civil;

        -- Cálculo años servicio: meses entre fechas /12 truncado
        v_anios := TRUNC(MONTHS_BETWEEN(v_fecha, v_fcont)/12);

        -- LETRAS APELLIDO POR ESTADO CIVIL
        CASE UPPER(v_ec)
          WHEN 'CASADO' THEN v_letras := LOWER(SUBSTR(v_ape,1,2));
          WHEN 'ACUERDO DE UNION CIVIL' THEN v_letras := LOWER(SUBSTR(v_ape,1,2));
          WHEN 'DIVORCIADO' THEN v_letras := LOWER(SUBSTR(v_ape,1,1) || SUBSTR(v_ape,-1,1));
          WHEN 'SOLTERO' THEN v_letras := LOWER(SUBSTR(v_ape,1,1) || SUBSTR(v_ape,-1,1));
          WHEN 'VIUDO' THEN v_letras := LOWER(SUBSTR(v_ape,-3,2));
          WHEN 'SEPARADO' THEN v_letras := LOWER(SUBSTR(v_ape,-2,2));
          ELSE v_letras := LOWER(SUBSTR(v_ape,1,2));
        END CASE;

        -- Armo NOMBRE_USUARIO: 1ra letra estado civil + 3 primeras letras nombre + largo nombre + * + último dígito sueldo + DV + años + X (si menos de 10 años)
        v_user :=
          LOWER(SUBSTR(v_ec,1,1)) ||
          LOWER(SUBSTR(v_nom,1,3)) ||
          LENGTH(v_nom) || '*' ||
          MOD(TRUNC(v_sueldo),10) ||
          v_dv ||
          v_anios ||
          CASE WHEN v_anios < 10 THEN 'X' ELSE '' END;
    
        -- Armo CLAVE_USUARIO: dig3_run + (anio_nac+2) + (ult3_sueldo-1) + letras + id_emp + MMYYYY
        v_pass :=
          SUBSTR(LPAD(TO_CHAR(v_run),8,'0'),3,1) ||
          (EXTRACT(YEAR FROM v_fnac) + 2) ||
          LPAD(TO_CHAR(MOD(TRUNC(v_sueldo),1000) - 1), 3, '0') ||
          v_letras ||
          v_id ||
          TO_CHAR(v_fecha,'MMYYYY');

        -- Inserto registro en usuario_clave (6 columnas exactas)
        INSERT INTO usuario_clave(id_emp, numrun_emp, dvrun_emp, nombre_empleado, nombre_usuario, clave_usuario)
        VALUES (v_id, v_run, v_dv, v_nom||' '||v_ape||' '||v_apm, v_user, v_pass);

        v_ok := v_ok + 1;
    END LOOP;

    -- VALIDO transacción: COMMIT solo si procesé todos
    IF v_ok = v_total THEN
        COMMIT;
        DBMS_OUTPUT.PUT_LINE('OK. COMMIT. Procesados: '||v_ok);
    ELSE
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ERROR. ROLLBACK. Procesados: '||v_ok||' / '||v_total);
    END IF;

END;
/

-- Verificación del trabajo (EJECUTAR LO SIGUIENTE): 
-- SELECT * FROM USUARIO_CLAVE ORDER BY id_emp;

