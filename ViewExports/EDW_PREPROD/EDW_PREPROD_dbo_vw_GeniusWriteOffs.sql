
CREATE VIEW [dbo].[vw_GeniusWriteOffs]
AS
    SELECT  LTRIM(RTRIM(CONVERT(VARCHAR(25),BLCNCD))) CompanyCode ,
            CONVERT(VARCHAR(25),BLMABN) GeniusBranch ,
            bmap.BranchName EDWBranch ,
            CONVERT(DATETIME,EDW_Staging.dbo.udfOconv(zse5.E5DJD1)) EntryDate ,
            CONVERT(VARCHAR(25),zse5.E5TAQR) TransRef1 ,
            CONVERT(VARCHAR(25),zse5.E5TAQS) TransRef2 ,
            CONVERT(VARCHAR(50),zse5.E5PGTX) TransDescription ,
            CONVERT(VARCHAR(10),zse5.E5TAQV) AuditNumber ,
            zse5.E5TARC ClosedAmountOriginal ,
            zse5.E5TARA ClosedAmountAccounting ,
            zse5.E5TARB ClosedAmountBase ,
            CONVERT(VARCHAR(10),'20' + SUBSTRING(zse5.E5SQTX, 2, 2) + '/' + RIGHT(zse5.E5SQTX, 2)) AccountingPeriod ,
            CONVERT(VARCHAR(25),ISNULL(COALESCE(zuma.MAMAC1, zuma1.MAMAC1), '')) DeptCode ,
			lpd.PD_NAME AS DeptName,

            --zse5.E5M1CD OrigCurrency ,
            moc.ORIG_CURR_CD OriginalCurrency
    FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5
            INNER JOIN SRC_GENIUS_DB.dbo.ZABLDF00_AccountMaster ON E5MPNB = BLMPNB
            INNER JOIN EDW_Staging.dbo._USBranchMappings bmap ON bmap.Branch = BLMABN
            LEFT JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON zuma.MAMANU = E5MANU
                                                              AND zuma.MAMASE = E5MASE
            LEFT JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma1 ON zuma1.MAPORF = E5TAQR
            LEFT JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting zse5_de ON zse5_de.E5TAQV = zse5.E5DEIS
            LEFT JOIN EDW_PREPROD.dbo.map_original_currency moc ON moc.OLD_ORIG_CURR_CD = zse5.E5M1CD COLLATE Latin1_General_CI_AI
			LEFT JOIN (SELECT DISTINCT [Product Department Name] PD_NAME,[Product Department Code] PD_CODE
FROM EDW_PREPROD.dbo.LOOKUP_PRODUCT_DEPT_LOB
) lpd ON lpd.PD_CODE = COALESCE(zuma.MAMAC1, zuma1.MAMAC1) COLLATE Latin1_General_CI_AI 
    WHERE   BLMHCD = 'WOFF'
           
    


