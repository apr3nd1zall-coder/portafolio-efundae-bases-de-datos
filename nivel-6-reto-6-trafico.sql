CREATE TABLE trafico_web (
  visita_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  acceso timestamptz NOT NULL,
  ip inet NOT NULL,
  pagina text NOT NULL CHECK (pagina LIKE '/%'),
  permanencia_s integer NOT NULL CHECK (permanencia_s BETWEEN 0 AND 3600),
  insertado_en timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX trafico_web_acceso_idx ON trafico_web(acceso);
CREATE INDEX trafico_web_pagina_acceso_idx ON trafico_web(pagina, acceso);

CREATE VIEW resumen_paginas AS
SELECT pagina, count(*)::integer AS visitas,
       round(avg(permanencia_s),2)::double precision AS media_s
FROM trafico_web GROUP BY pagina;

CREATE VIEW resumen_horas AS
SELECT date_trunc('hour', acceso AT TIME ZONE 'UTC') AS hora_utc,
       count(*)::integer AS visitas
FROM trafico_web GROUP BY 1;

-- Consultas del panel
SELECT pagina, visitas FROM resumen_paginas ORDER BY visitas DESC,pagina;
SELECT hora_utc, visitas FROM resumen_horas ORDER BY visitas DESC,hora_utc;
SELECT pagina, media_s FROM resumen_paginas ORDER BY media_s DESC,pagina;

