-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_src_websure_pi_profact


CREATE PROCEDURE actuarial.usp_src_websure_pi_profact
AS

--------------------------------------------------------------------------------
-- Name:   actuarial.usp_src_websure_pi_profact
--------------------------------------------------------------------------------
-- Desc:   SELECT statement for DFT_WEBSURE_PI_PROFACT in PKG_ETL_Actuarial 
-- Tables: WEBSURE_PI_PROFACT 
--------------------------------------------------------------------------------
-- Date       Author  Description
--------------------------------------------------------------------------------
-- 2021-10-20 SAS     Created stored procedure from SRC
--                    SD-119744 Included data for Engineers and Management Con
-- 2024-02-01 B. Dej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
--
--------------------------------------------------------------------------------
BEGIN
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    ----------------------------------------------------------------------------
    WITH
    ----------------------------------------------------------------------------
    WEBSURE_PI
      --------------------------------------------------------------------------
      AS (
         --WEBSURE_PI
         --E&O -> Further Details -> PI Q Main
         -----------------------------------------------------------------------
         SELECT      DISTINCT level1.RecordID,
                              --------------------------------------------------
                              (LTRIM(
                                   RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS VARCHAR(15)) + '/'
                                          + CAST(ISNULL(pol.PolicyCode, '-9999') AS VARCHAR(10)))))) AS PlcyNbr,
                              --, level1.TabName, level1.FormName
                              --, MAX(commission.ExtraNumeric1) AS CommissionPerc
                              commission.ExtraNumeric1 AS CommissionPerc,
                              level1.ExtraNumeric3 AS [FeesTurnoverORIG],
                              level1.ExtraNumeric4 AS [YearsClaimsFree],
                              level1.ExtraNumeric2 AS [YearsEstablished],
                              level1.ExtraNumeric5 AS [AvgContractFeeORIG],
                              level1.ExtraNumeric22 AS [RetentionORIG],
                              level1.ExtraNumeric21 AS [AttachmentORIG],
                              level1.ExtraNumeric1 AS [OCCPARTOFORIG],
                              NULLIF(level1.ExtraInfo41, '') AS [DutyToWarnExtensionProvided],
                              level1.ExtraNumeric13 AS [OtherUWFactor]
           ---------------------------------------------------------------------
           FROM      aw_stg.websure.qryEDW_Policy AS pol
           ---------------------------------------------------------------------
           LEFT JOIN aw_stg.websure.tblExtraInfo AS level1
             ON pol.PolicyCode        = level1.RecordID
           ---------------------------------------------------------------------
           LEFT JOIN aw_stg.websure.tblExtraInfo AS commission
             ON pol.PolicyCode        = commission.RecordID
            AND commission.TabName    = 'Commission'
            AND commission.ExtraInfo1 = 'PI'
           ---------------------------------------------------------------------
           JOIN      aw_stg.websure.qryEDW_NLTransactions AS nlt -- include this join to exclude anything with no transactions
             ON pol.PolicyCode        = nlt.PolicyCode
          ----------------------------------------------------------------------
          WHERE      1         = 1
            --------------------------------------------------------------------
            AND      pol.SchemeCode IN ( 612, 672, 692 )
            AND      pol.CoverFrom  >= '2017-12-16' --  we only want to count 2018/01 values
            --AND level1.RecordID = 399713
            --AND level1.RecordID = 392643
            AND      level1.TabName = 'PI Q'
    -- not sure about this filter?
    --AND pol.ExtraNumeric5 = 1 --PI   -- not sure about this filter? It's filtering out 392643 so don't use it.
    ----------------------------------------------------------------------------
    ),
    ----------------------------------------------------------------------------
    WEBSURE_PI_PROFACT
      --------------------------------------------------------------------------
      AS (
         --E&O -> Further Details -> PI Q #2
         -----------------------------------------------------------------------
         --subset of PI Q
         SELECT      DISTINCT fir.PlcyNbr,
                              --------------------------------------------------
                              -- eng.RecordID, 
                              -- eng.LineNumber
                              --, eng.TabName
                              --------------------------------------------------
                              CASE
                                   WHEN eng.TabName IN ( --
                                       'D&C Activites', --
                                       'Notional Fee Adj D&C' ) THEN 'DC Activity'
                                   WHEN eng.TabName = 'PI' THEN 'Professional Activity'
                                   ELSE eng.TabName END AS TableType,
                              --------------------------------------------------
                              -- CASE
                              --      WHEN eng.TabName = 'D&C Activites' THEN 'DC Activity'
                              --      WHEN eng.TabName = 'PI' THEN 'Professional Activity'
                              --      ELSE eng.TabName END AS TableType,
                              --------------------------------------------------
                              CASE
                                   WHEN eng.TabName = 'D&C Activites' THEN 'D&C'
                                   ELSE lkpMain.Name END AS ClassOfBusiness,
                              --------------------------------------------------
                              --, lkpMain.Name AS ClassOfBusiness
                              --, eng.ExtraInfo1 AS Activity
                              --------------------------------------------------
                              CASE
                                   WHEN eng.TabName IN ( 'PI' ) THEN lkpBasis.Name
                                   ELSE eng.ExtraInfo1 END AS Activity,
                              --------------------------------------------------
                              --, lkpBasis.Name AS Activity
                              --, eng.ExtraInfo2 AS [Main]
                              --, eng.ExtraInfo3 AS [Tag]
                              --------------------------------------------------
                              --D&C Activites
                              CASE
                                   WHEN eng.TabName IN ( --
                                       'Engineers Client type', --
                                       'Man Con Client type', 'PI', --
                                       'Notional Fee Adj D&C' ) THEN --
                                       ISNULL(eng.ExtraNumeric1, 0.00) --
                                   ELSE 0.00 END AS ActivityPerc,
                              -- can only find values for this column for PI records
                              -- SD-119744 SAS Not any more - now there is data for
                              --           Engineers and Man Con included
                              --------------------------------------------------
                              eng.ExtraNumeric2 AS Factor,
                              eng.tabName
           ---------------------------------------------------------------------
           FROM      WEBSURE_PI AS fir
           ---------------------------------------------------------------------
           JOIN      aw_stg.websure.tblExtraInfo AS eng
             ON eng.RecordID                 = fir.RecordID
           --------------------------------------------------------------------- 
           LEFT JOIN aw_stg.websure.qryEDW_Lookup AS lkpMain
             ON CASE
                     WHEN eng.TabName IN ( 'PI' ) THEN eng.ExtraInfo1
                     ELSE eng.ExtraInfo2 END = lkpMain.Code
            AND lkpMain.ListID               = 'PIMAIN'
           ---------------------------------------------------------------------
           LEFT JOIN aw_stg.websure.qryEDW_Lookup AS lkpBasis
             ON CASE
                     WHEN eng.TabName IN ( 'PI' ) THEN eng.ExtraInfo2
                     ELSE eng.ExtraInfo3 END = lkpBasis.Code
            AND lkpBasis.ListID              = 'PI_BASIS'
          ----------------------------------------------------------------------
          WHERE      1                           = 1
            --------------------------------------------------------------------
            --AND eng.RecordID = 223773
            --AWCD12694/436023
            --AWCD00589/392643
            AND      (   ISNULL(eng.ExtraNumeric1, 0) != 0
                    OR   ISNULL(eng.ExtraNumeric2, 0) != 0)
            --------------------------------------------------------------------
            AND      eng.TabName IN ( 'Engineers Client type', --
                                      'Man Con Client type', 'D&C Activites', --
                                      'Notional Fee Adj D&C', 'PI' )
    --   AND      fir.PlcyNbr IN ( 'AWCD22206/592173', 'AWCD18813/523053' )
    ----------------------------------------------------------------------------
    --ORDER BY eng.RecordID, eng.TabName, eng.LineNumber
    --ORDER BY 3, 4
    ----------------------------------------------------------------------------
    )
    --SELECT * FROM #WEBSURE_PI_PROFACT
    ----------------------------------------------------------------------------
    -- Main Query
    ----------------------------------------------------------------------------
    SELECT PlcyNbr,
           ---------------------------------------------------------------------
           TableType,
           ClassOfBusiness,
           Activity,
           ---------------------------------------------------------------------
           MAX(ActivityPerc) AS ActivityPerc,
           MAX(Factor) AS Factor
      --------------------------------------------------------------------------
      FROM WEBSURE_PI_PROFACT
     ---------------------------------------------------------------------------
     -- WHERE Activity IS NULL
     ---------------------------------------------------------------------------
     GROUP BY PlcyNbr,
              ------------------------------------------------------------------
              TableType,
              ClassOfBusiness,
              Activity
    ----------------------------------------------------------------------------
    HAVING MAX(ActivityPerc) != 0
     ---------------------------------------------------------------------------
     ORDER BY PlcyNbr,
              ------------------------------------------------------------------
              TableType,
              ClassOfBusiness,
              Activity,
              ------------------------------------------------------------------
              MAX(ActivityPerc),
              MAX(Factor);
--------------------------------------------------------------------------------
END;