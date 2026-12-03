
CREATE VIEW [SAP].[etl_audit_report]
AS
/*****************************************************************************
**      Name:   SAP.etl_audit_report  (VIEW)
**      Desc:   Consolidated ETL audit report for a parent run.
**              - Shows import (file) steps, related transform step, and the
**                final load step (if present).
**              - Derives end time from the deepest available stage:
**                  COALESCE(final_load.end, transform.end, import.end)
**              - Computes file_number per transform batch (row_number).
**              - Surfaces key metadata: source file, rows processed, comments,
**                process types, and result codes across stages.
**
**      Columns:
**          parent_etl_audit_key   -- Master run audit key
**          etl_audit_key          -- Import step audit key
**          import_process_name    -- Import SSIS package name
**          start_datetime         -- Import start time
**          end_datetime           -- Best-available end time
**          process_type           -- Import process type
**          file_number            -- Ordinal in the transform batch
**          import_result_code     -- Import result (0 OK, <>0 error)
**          source_file            -- Imported file path/name
**          rows_processed         -- Rows handled by import
**          parameters             -- Import parameters
**          import_comments        -- Import comments
**          process_name           -- Transform package (b.process_name)
**          transform_procedure    -- Procedure name or destination
**          transform_process_type -- Transform process type
**          transform_result_code  -- Transform result
**          transform_comment       -- Transform comments
**          file_group             -- File group (stored in b.parameters)
**          transform_procedure_typ-- Final load process type
**          source_table           -- Final load source
**          destination_table      -- Final load destination
**          final_rows_processed   -- Rows from last final load in batch
**          final_comment          -- Final load comment
**
**      Joins:
**          a = import step           (process_type = 'SSIS.import_file')
**          b = transform step        (join on b.source_name = a.process_name)
**          c = final load step       (join on c.process_name = b.destination_name)
**
**      Date:       Author:         Description:
**      ----------  --------------  -------------------------------------------
**      03/02/2026  Dmytro Muza     Added documentation header; no logic changes.
**
*****************************************************************************/
SELECT
      a.parent_etl_audit_key
    , a.etl_audit_key
    , a.process_name AS [import_process_name]
    , a.start_datetime
    , COALESCE(c.end_datetime, b.end_datetime, a.end_datetime) AS end_datetime
    , a.process_type
    , ROW_NUMBER() OVER (PARTITION BY b.etl_audit_key ORDER BY a.etl_audit_key) AS [file_number]
    , a.result_code AS [import_result_code]
    , a.source_name AS [source_file]
    , a.rows_processed
    , a.parameters
    , a.comment AS [import_comments]
    , b.process_name
    , ISNULL(c.process_name, b.destination_name) AS [transform_procedure]
    , b.process_type AS [transform_process_type]
    , b.result_code AS [transform_result_code]
    , b.comment AS [transform_comment]
    , b.parameters AS [file_group]
    , c.process_type AS [transform_procedure_type]
    , c.source_name AS [source_table]
    , c.destination_name AS [destination_table]
    , CASE
        WHEN ROW_NUMBER() OVER (PARTITION BY b.etl_audit_key ORDER BY a.etl_audit_key DESC) = 1
             THEN c.rows_processed
      END AS [final_rows_processed]
    , c.comment AS [final_comment]
FROM ETL.SAP.etl_audit a
LEFT JOIN ETL.SAP.etl_audit b
    ON b.source_name = a.process_name
   AND a.parent_etl_audit_key = b.parent_etl_audit_key
   AND b.process_type = 'SSIS.transform'
LEFT JOIN ETL.SAP.etl_audit c
    ON c.process_name = b.destination_name
   AND c.parent_etl_audit_key = b.parent_etl_audit_key
WHERE a.process_type = 'SSIS.import_file';

