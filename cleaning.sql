---- FUNCIÓN INITCAP
--IF OBJECT_ID('dbo.InitCap', 'FN') IS NOT NULL
--    DROP FUNCTION dbo.InitCap;
--GO

--CREATE FUNCTION dbo.InitCap (@text NVARCHAR(MAX))
--RETURNS NVARCHAR(MAX)
--AS
--BEGIN
--    RETURN (
--        SELECT STUFF(
--            (SELECT ' ' + UPPER(LEFT(value, 1)) + LOWER(SUBSTRING(value, 2, LEN(value)))
--             FROM STRING_SPLIT(@text, ' ')
--             FOR XML PATH('')), 1, 1, '')
--    );
--END;
--GO

-- 2. VISTA PREVIA DE LA TABLA ORIGINAL
SELECT * FROM customer_order.dbo.customer_order;

-- 3. TRADUCCIÓN DE ESTADOS DE ORDEN
SELECT order_status,
    CASE
        WHEN LOWER(order_status) = 'pending' THEN 'Pendiente'
        WHEN LOWER(order_status) = 'shipped' THEN 'Enviado'
        WHEN LOWER(order_status) = 'delivered' THEN 'Entregado'
        WHEN LOWER(order_status) = 'returned' THEN 'Devuelto'
        WHEN LOWER(order_status) = 'refunded' THEN 'Reembolsado'
        ELSE 'Otro'
    END AS categoria_estado_orden
FROM customer_order.dbo.customer_order;

-- 4. LIMPIEZA Y TRADUCCIÓN DE PRODUCTOS
SELECT product_name,
    CASE
        WHEN LOWER(product_name) LIKE '%apple%' THEN 'Apple Watch'
        WHEN LOWER(product_name) LIKE '%samsung%' THEN 'Samsung Galaxy S22'
        WHEN LOWER(product_name) LIKE '%google%' THEN 'Google Pixel'
        WHEN LOWER(product_name) LIKE '%iphone%' THEN 'Iphone 14'
        WHEN LOWER(product_name) LIKE '%macbook%' THEN 'Macbook Pro'
        ELSE 'Otro'
    END AS nombre_producto_limpio
FROM customer_order.dbo.customer_order;

-- 5. CONVERSIÓN
SELECT quantity,
    CASE
        WHEN LOWER(CAST(quantity AS VARCHAR)) = 'one' THEN 1
        WHEN LOWER(CAST(quantity AS VARCHAR)) = 'two' THEN 2
        ELSE TRY_CAST(quantity AS INT)
    END AS cantidad_limpia
FROM customer_order.dbo.customer_order;

-- 6. APLICACIÓN DE LA FUNCIÓN INITCAP
SELECT 
    customer_name,
    dbo.InitCap(customer_name) AS nombre_cliente_formateado
FROM customer_order.dbo.customer_order;

-- 7. DETECCIÓN DE DUPLICADOS (SUBQUERY)
SELECT *
FROM (
    SELECT *,
        ROW_NUMBER() OVER(
            PARTITION BY LOWER(email), LOWER(product_name)
            ORDER BY order_id) AS ordenes_duplicadas
    FROM customer_order.dbo.customer_order
) AS consulta_limpia 
WHERE ordenes_duplicadas = 1;

-- 8. QUERY FINAL UNIFICADO (LIMPIEZA, TRADUCCIÓN Y DEDUPLICACIÓN)
WITH datos_limpios AS (
    SELECT
        order_id,
        dbo.InitCap(customer_name) AS nombre_cliente,
        email,
        CASE 
            WHEN LOWER(order_status) = 'pending' THEN 'Pendiente'
            WHEN LOWER(order_status) = 'shipped' THEN 'Enviado'
            WHEN LOWER(order_status) = 'delivered' THEN 'Entregado'
            WHEN LOWER(order_status) = 'returned' THEN 'Devuelto'
            WHEN LOWER(order_status) = 'refunded' THEN 'Reembolsado'
            ELSE 'Otro'
        END AS categoria_estado_orden,
        CASE
            WHEN LOWER(product_name) LIKE '%apple%' THEN 'Apple Watch'
            WHEN LOWER(product_name) LIKE '%samsung%' THEN 'Samsung Galaxy S22'
            WHEN LOWER(product_name) LIKE '%google%' THEN 'Google Pixel'
            WHEN LOWER(product_name) LIKE '%iphone%' THEN 'Iphone 14'
            WHEN LOWER(product_name) LIKE '%macbook%' THEN 'Macbook Pro'
            ELSE 'Otro'
        END AS nombre_producto_limpio,
        CASE
            WHEN LOWER(CAST(quantity AS VARCHAR)) = 'one' THEN 1
            WHEN LOWER(CAST(quantity AS VARCHAR)) = 'two' THEN 2
            ELSE TRY_CAST(quantity AS INT)
        END AS cantidad_limpia, 
        COALESCE(
            TRY_CONVERT(DATE, order_date, 120),
            TRY_CONVERT(DATE, order_date, 101)
        ) AS fecha_orden_estandarizada
    FROM customer_order.dbo.customer_order
    WHERE customer_name IS NOT NULL
        AND email IS NOT NULL
        AND order_date IS NOT NULL
),
datos_sin_duplicados AS (
    SELECT *,
        ROW_NUMBER() OVER(
            PARTITION BY LOWER(email), LOWER(nombre_producto_limpio)
            ORDER BY order_id) AS ordenes_duplicadas
    FROM datos_limpios
)
SELECT 
    order_id,
    nombre_cliente,
    email,
    categoria_estado_orden,
    nombre_producto_limpio,
    cantidad_limpia,
    fecha_orden_estandarizada
FROM datos_sin_duplicados
WHERE ordenes_duplicadas = 1;