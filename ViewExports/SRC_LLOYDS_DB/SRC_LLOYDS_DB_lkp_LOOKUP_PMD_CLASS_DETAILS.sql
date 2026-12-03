
CREATE VIEW lkp.LOOKUP_PMD_CLASS_DETAILS
AS

--------------------------------------------------------------------------------
-- View: lkp.LOOKUP_PMD_CLASS_DETAILS
--------------------------------------------------------------------------------
-- Luke Barnett raised this request in SD-172494
-- This view uses and replaces what was previously implemented as a static table.
-- Changes made in the source table need to be replicated to the destination table.
-- This is a small table, currently with 124 rows, which makes around 10 rows per year.  
-- The data is not subject to frequent updates and ideally will be in place prior to each new year.
-- The data consists of estimated loss ratios for the year by class of business.
--------------------------------------------------------------------------------
-- Lloyds policies are allocated to a certain â€˜Lloyds Class of Businessâ€™. 
-- Periodically we inform Lloyds what we expect our Loss Ratio for that Class to be.
-- To support underwriting operations we have a number of reports to compare what
-- a policies loss ratio is and how it compares to the loss ratio for the Class.
-- Underwriting Opâ€™s can then look into any instances where the differential 
-- between the two is exceptional.
-- To store these ratios there is a MDS entity which Luke updates when required
-- and there is also a static data table SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS_DETAILS which needs updating.
-- Note the format in the table is the inverse of the entry in the MDS entity 
-- eg 0.4 vs 40 (one is a ratio one is a per cent). [Paul Creedon]
--------------------------------------------------------------------------------
-- 2021-11-16 SAS Created for SD-172494 ULRs to Framework Table
-- 2021-11-22 SAS Added provision for dodgy non-numeric MDS data in the calculation
--------------------------------------------------------------------------------
-- 2021-11-19 Rows: 124 Runtime: 00:00:00.124
--------------------------------------------------------------------------------
WITH cte_cob70
  AS (
     ---------------------------------------------------------------------------
     -- Remap of COB70
     ---------------------------------------------------------------------------
     SELECT 'COB70' AS old_cob_code,
            cob_code
       FROM (   VALUES ('COB70AVAL'),
                       ('COB70AVAS'),
                       ('COB70AVGA')) AS t (cob_code) ),
     ---------------------------------------------------------------------------
     cte_src
  AS (
     ---------------------------------------------------------------------------
     SELECT
         -----------------------------------------------------------------------
                 COALESCE(c70.cob_code, lclr.cob_code) AS ClassCode,
                 yoa_code AS YearOfAccount,
                 IIF(ISNUMERIC(gross_net_loss_ratio) = 1, gross_net_loss_ratio * 100.0000, 0.00000) AS BusinessPlanLossRatioPercent,
                 IIF(ISNUMERIC(gross_gross_loss_ratio) = 1, gross_gross_loss_ratio * 100.0000, 0.0000) AS BusinessPlanGrossLossRatioPercent
       -------------------------------------------------------------------------
       FROM      mds.mdm.Lloyds_COB_Loss_Ratio AS lclr
       -------------------------------------------------------------------------
       LEFT JOIN cte_cob70 AS c70
         ON c70.old_cob_code = lclr.cob_code
      --------------------------------------------------------------------------
      WHERE      VersionFlag = 'Current'
        AND      ValidationStatus = 'Validation Succeeded'
        AND      yoa_code         > '2014'
     ---------------------------------------------------------------------------
     ),
     ---------------------------------------------------------------------------
     cte_Static
  AS (
     ---------------------------------------------------------------------------
     SELECT
         -----------------------------------------------------------------------
            ClassCode,
            YearOfAccount,
            BusinessPlanLossRatioPercent,
            BusinessPlanGrossLossRatioPercent
       -------------------------------------------------------------------------
       FROM SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS_DETAILS_STATIC
      --------------------------------------------------------------------------
      WHERE YearOfAccount <= '2014'
     ---------------------------------------------------------------------------
     )
--------------------------------------------------------------------------------
SELECT ClassCode,
       YearOfAccount,
       BusinessPlanLossRatioPercent,
       BusinessPlanGrossLossRatioPercent
  FROM cte_Static
--------------------------------------------------------------------------------
UNION --ALL Commented to induce sort order: ClassCode, YearOfAccount
--------------------------------------------------------------------------------
SELECT ClassCode,
       YearOfAccount,
       BusinessPlanLossRatioPercent,
       BusinessPlanGrossLossRatioPercent
  FROM cte_src;
--------------------------------------------------------------------------------

