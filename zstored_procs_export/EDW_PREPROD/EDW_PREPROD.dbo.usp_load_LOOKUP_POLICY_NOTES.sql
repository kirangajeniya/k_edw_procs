-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_NOTES

     -- EXEC usp_load_LOOKUP_POLICY_NOTES
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_POLICY_NOTES]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_NOTES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_POLICY_NOTES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		02/16/2016	Kevin Broderick		Create lookup as requested by COT for reporting.
	**		10/25/2016	Chris O Toole		Add Genius policy additional fields notes.
	**		05/22/2017	Chris O Toole		Add Contract Certainty - Q&A.
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE  
		@ContractCertainty_data_datetime DATETIME ,
		@vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_NOTES

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_POLICY_NOTES
                ( PolicyNumber ,
                  Code ,
                  Description ,
                  CreatedDate ,
                  AmendedDate ,
                  Note
                )
                SELECT  p.sPolicyReference AS PolicyNumber ,
                        topn.sCode AS Code ,
                        topn.sLongDescription AS Description ,
                        pn.dtCreated AS dateCreated ,
                        pn.dtAmended AS dateAmended ,
                        LEFT(AW_SRC.dbo.fnParseRtf(ebd.blobData),
                             LEN(AW_SRC.dbo.fnParseRtf(ebd.blobData)) - 1) COLLATE DATABASE_DEFAULT AS blobDataText
                FROM    SRC_LLOYDS_DB.dbo.Policy p
                        INNER JOIN SRC_LLOYDS_DB.dbo.PolicyNote pn ON pn.lPolicyKey = p.lPolicyKey
                        INNER JOIN SRC_LLOYDS_DB.dbo.TypeofPolicyNote topn ON topn.lTypeOfPolicyNoteKey = pn.lTypeOfPolicyNoteKey
                        INNER JOIN SRC_LLOYDS_DB.dbo.EntityBlobData ebd ON ebd.lEntityBlobDataKey = pn.lNotesBlob
                WHERE   topn.sCode IN ( 'BVAL', 'CONF', 'DEDU', 'LS', 'SANC',
                                        'TAX', 'WORD' )


		/*10/25/2016 Add GENIUS Policy Notes*/
        DELETE  dbo.LOOKUP_POLICY_NOTES
        WHERE   CreatedDate IS  NULL;
				  
        IF OBJECT_ID(N'tempdb..#HORIZON_TEMP', N'U') IS NOT NULL
            DROP TABLE #HORIZON_TEMP;
			
        WITH    HORIZON_SOURCE
                  AS ( SELECT   mst.MAPORF AS Master_Reference ,
                                nrr.NRNRSQ NARRATIVE_LINE_SEQ ,
                                CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 12,
                                                              6))) BETWEEN '|0001|'
                                                              AND
                                                              '|9999|'
                                     THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13,
                                                              4)))
                                END AS CODE1 ,
                                CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 12,
                                                              6))) BETWEEN '|0001|'
                                                              AND
                                                              '|9999|'
                                     THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9,
                                                              3)))
                                END AS CODE_GROUP ,
                                CASE WHEN ( ( LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              12, 6))) = '|0034|'
                                              OR LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              12, 6))) = '|0043|'
                                            )
                                            AND LEN(LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              18, 75)))) BETWEEN 7
                                                              AND
                                                              7
                                          )
                                     THEN ( CONVERT (CHAR(20), CAST(CAST(( ( ( SUBSTRING(nrr.NRNRNR,
                                                              18, 3) + 1900 )
                                                              * 10000 )
                                                              + ( ( SUBSTRING(nrr.NRNRNR,
                                                              21, 2) ) * 100 )
                                                              + SUBSTRING(nrr.NRNRNR,
                                                              23, 2) ) AS CHAR(20)) AS DATE), 106) )
                                     WHEN ( ( LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              12, 6))) = '|0034|'
                                              OR LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              12, 6))) = '|0043|'
                                            )
                                            AND LEN(LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              18, 75)))) BETWEEN 6
                                                              AND
                                                              6
                                          )
                                     THEN ( CONVERT (CHAR(20), CAST(CAST(( ( ( SUBSTRING(nrr.NRNRNR,
                                                              18, 2) + 1900 )
                                                              * 10000 )
                                                              + ( ( SUBSTRING(nrr.NRNRNR,
                                                              20, 2) ) * 100 )
                                                              + SUBSTRING(nrr.NRNRNR,
                                                              22, 2) ) AS CHAR(20)) AS DATE), 106) )
                                     WHEN ( ( LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              12, 6))) = '|0034|'
                                              OR LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              12, 6))) = '|0043|'
                                            )
                                            AND LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              18, 75))) = '0'
                                          ) THEN ( '' )
                                     WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 12,
                                                              6))) BETWEEN '|0001|'
                                                              AND
                                                              '|9999|'
                                     THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 18,
                                                              75)))
                                END AS TEXT1
                       FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
                                INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                                AS Company ON mst.MAPNSN = Company.NCNACD
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section
                                AS sec ON mst.MAMANU = sec.SKMANU
                                          AND mst.MAMASE = sec.SKMASE
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                                AS secd ON sec.SKMANU = secd.SFMANU
                                           AND sec.SKMASE = secd.SFMASE
                                           AND sec.SKRKRS = secd.SFRKRS
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                AS cov ON secd.SFMANU = cov.COMANU
                                          AND secd.SFMASE = cov.COMASE
                                          AND secd.SFRKRS = cov.CORKRS
                                          AND secd.SFSDSQ = cov.COSDSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 AS ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 AS ext ON ced.M0EDSG = ext.MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine
                                AS nrr ON cov.COCVNG = nrr.NRNRGU
                       WHERE    1 = 1
                                AND cov.COCTCO = 'AFLD'
                                AND ( SUBSTRING(nrr.NRNRNR, 12, 6) BETWEEN '|0000|'
                                                              AND
                                                              '|9999|' )
                     ),
                CTE_HORIZON
                  AS ( SELECT   Master_Reference ,
                                CODE1 ,
                                CODE_GROUP ,
                                ROW_NUMBER() OVER ( PARTITION BY Master_Reference,
                                                    CODE1, CODE_GROUP ORDER BY CODE1, CODE_GROUP, NARRATIVE_LINE_SEQ ) GroupRowCounter ,
                                ROW_NUMBER() OVER ( PARTITION BY Master_Reference,
                                                    CODE1 ORDER BY CODE1, CODE_GROUP, NARRATIVE_LINE_SEQ ) CodeRowCounter ,
                                ROW_NUMBER() OVER ( PARTITION BY Master_Reference ORDER BY CODE1, CODE_GROUP, NARRATIVE_LINE_SEQ ) PolicyRowCounter ,
                                COUNT(*) OVER ( PARTITION BY Master_Reference,
                                                CODE1, CODE_GROUP ) MaxGroupRowCounter ,
                                COUNT(*) OVER ( PARTITION BY Master_Reference,
                                                CODE1 ) MaxCodeRowCounter ,
                                COUNT(*) OVER ( PARTITION BY Master_Reference ) MaxPolicyRowCounter ,
                                CAST(TEXT1 AS VARCHAR(200)) TEXT1
                       FROM     HORIZON_SOURCE
                       WHERE    CODE1 NOT IN ( '0010', '0022' ) --     AND master_reference='C026384/001'                                     
                     ),
                CTE_HORIZON_ALL
                  AS ( SELECT   CTE_HORIZON.Master_Reference ,
                                CTE_HORIZON.CODE1 ,
                                CTE_HORIZON.CODE_GROUP ,
                                0 GroupCounter ,
                                CTE_HORIZON.GroupRowCounter AS RowCounter ,
                                CTE_HORIZON.GroupRowCounter ,
                                CTE_HORIZON.CodeRowCounter ,
                                CTE_HORIZON.PolicyRowCounter ,
                                CTE_HORIZON.MaxGroupRowCounter AS MaxRowCounter ,
                                CTE_HORIZON.MaxGroupRowCounter ,
                                CTE_HORIZON.MaxCodeRowCounter ,
                                CTE_HORIZON.MaxPolicyRowCounter ,
                                CTE_HORIZON.TEXT1 ,
                                RTRIM(CVV235) AS CODE_DESCRIPTION ,
                                CVV237 AS CODE_TYPE
                       FROM     CTE_HORIZON
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ON CODE1 = CVV243  --AND CVV237 in ('POL','SEC') -- 
                                                              AND CVVG01 = 'EF'
                       UNION ALL
                       SELECT   CTE_HORIZON.Master_Reference ,
                                CTE_HORIZON.CODE1 ,
                                'GTo Codes' CODE_GROUP ,
                                0 GroupCounter ,
                                CTE_HORIZON.CodeRowCounter RowCounter ,
                                CTE_HORIZON.GroupRowCounter ,
                                CTE_HORIZON.CodeRowCounter ,
                                CTE_HORIZON.PolicyRowCounter ,
                                CTE_HORIZON.MaxCodeRowCounter MaxRowCounter ,
                                CTE_HORIZON.MaxGroupRowCounter ,
                                CTE_HORIZON.MaxCodeRowCounter ,
                                CTE_HORIZON.MaxPolicyRowCounter ,
                                CTE_HORIZON.TEXT1 ,
                                RTRIM(CVV235) AS CODE_DESCRIPTION ,
                                CVV237 AS CODE_TYPE
                       FROM     CTE_HORIZON
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ON CODE1 = CVV243
			  --AND CVV237 in ('POL','SEC') -- 
                                                              AND CVVG01 = 'EF'
                       UNION ALL
                       SELECT   CTE_HORIZON.Master_Reference ,
                                '|ALL2|' CODE1 ,
                                'GTo Groups' CODE_GROUP ,
                                0 GroupCounter ,
                                CTE_HORIZON.PolicyRowCounter RowCounter ,
                                CTE_HORIZON.GroupRowCounter ,
                                CTE_HORIZON.CodeRowCounter ,
                                CTE_HORIZON.PolicyRowCounter ,
                                CTE_HORIZON.MaxPolicyRowCounter MaxRowCounter ,
                                CTE_HORIZON.MaxGroupRowCounter ,
                                CTE_HORIZON.MaxCodeRowCounter ,
                                CTE_HORIZON.MaxPolicyRowCounter ,
                                CTE_HORIZON.TEXT1 ,
                                RTRIM(CVV235) AS CODE_DESCRIPTION ,
                                CVV237 AS CODE_TYPE
                       FROM     CTE_HORIZON
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ON CODE1 = CVV243
			  --AND CVV237 in ('POL','SEC') -- 
                                                              AND CVVG01 = 'EF'
                       UNION ALL
                       SELECT   CTE_HORIZON.Master_Reference ,
                                '|ALL|' CODE1 ,
                                'GTo Policy' CODE_GROUP ,
                                0 GroupCounter ,
                                CTE_HORIZON.PolicyRowCounter RowCounter ,
                                CTE_HORIZON.GroupRowCounter ,
                                CTE_HORIZON.CodeRowCounter ,
                                CTE_HORIZON.PolicyRowCounter ,
                                CTE_HORIZON.MaxPolicyRowCounter MaxRowCounter ,
                                CTE_HORIZON.MaxGroupRowCounter ,
                                CTE_HORIZON.MaxCodeRowCounter ,
                                CTE_HORIZON.MaxPolicyRowCounter ,
                                CTE_HORIZON.TEXT1 ,
                                RTRIM(CVV235) AS CODE_DESCRIPTION ,
                                CVV237 AS CODE_TYPE
                       FROM     CTE_HORIZON
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ON CODE1 = CVV243
			  --AND CVV237 in ('POL','SEC') -- 
                                                              AND CVVG01 = 'EF'
                     )
            SELECT  *
            INTO    #HORIZON_TEMP
            FROM    CTE_HORIZON_ALL;


        WITH    CTE_HORIZON_CONCATENATED
                  AS ( SELECT   HORIZON.Master_Reference ,
                                HORIZON.CODE1 ,
                                HORIZON.CODE_GROUP ,
                                HORIZON.CODE_DESCRIPTION ,
                                HORIZON.CODE_TYPE ,
                                CASE WHEN HORIZON.RowCounter = 1 THEN 1
                                     ELSE 0
                                END AS GroupCounter ,
                                HORIZON.RowCounter ,
                                HORIZON.MaxRowCounter ,
                                CASE WHEN HORIZON.CodeRowCounter = MaxCodeRowCounter
                                          AND HORIZON.CODE_GROUP = 'GTo Policy'
                                     THEN CAST ('|' + HORIZON.CODE_DESCRIPTION
                                          + '>|' + RTRIM(HORIZON.TEXT1) + '|<'
                                          + HORIZON.CODE_DESCRIPTION + '|' AS VARCHAR(4000))
                                     WHEN HORIZON.RowCounter = 1
                                          AND HORIZON.CODE_GROUP = 'GTo Policy'
                                     THEN CAST ('|' + HORIZON.CODE_DESCRIPTION
                                          + '>|' + HORIZON.TEXT1 AS VARCHAR(4000))
                                     WHEN HORIZON.CodeRowCounter = MaxCodeRowCounter
                                          AND HORIZON.CODE_GROUP = 'GTo Groups'
                                     THEN CAST ('|' + HORIZON.CODE_DESCRIPTION
                                          + '1>|' + RTRIM(HORIZON.TEXT1)
                                          + '|<' + HORIZON.CODE_DESCRIPTION
                                          + '1|' AS VARCHAR(4000))
                                     WHEN HORIZON.RowCounter = 1
                                          AND HORIZON.CODE_GROUP = 'GTo Groups'
                                     THEN CAST ('|' + HORIZON.CODE_DESCRIPTION
                                          + '1>|' + HORIZON.TEXT1 AS VARCHAR(4000))
                                     ELSE CAST (HORIZON.TEXT1 AS VARCHAR(4000))
                                END TEXT1
                       FROM     #HORIZON_TEMP HORIZON
                       WHERE    1 = 1
                                AND HORIZON.RowCounter = 1
                       UNION ALL
                       SELECT   HORIZON.Master_Reference ,
                                HORIZON.CODE1 ,
                                HORIZON.CODE_GROUP ,
                                HORIZON.CODE_DESCRIPTION ,
                                HORIZON.CODE_TYPE ,
                                CASE WHEN HORIZON.GroupRowCounter = HORIZON.MaxGroupRowCounter
                                          AND HORIZON.CodeRowCounter = HORIZON.MaxCodeRowCounter
                                     THEN ( 1 )
                                     WHEN HORIZON.GroupRowCounter = HORIZON.MaxGroupRowCounter
                                     THEN 1
                                          + CTE_HORIZON_CONCATENATED.GroupCounter
                                     ELSE CTE_HORIZON_CONCATENATED.GroupCounter
                                END AS GroupCounter ,
                                HORIZON.RowCounter ,
                                HORIZON.MaxRowCounter ,
                                CASE WHEN HORIZON.CodeRowCounter = 1
                                          AND HORIZON.RowCounter <> 1
                                          AND HORIZON.CodeRowCounter = HORIZON.MaxCodeRowCounter
                                          AND HORIZON.CODE_GROUP = 'GTo Policy'
                                     THEN CAST (CTE_HORIZON_CONCATENATED.TEXT1
                                          + '|' + HORIZON.CODE_DESCRIPTION
                                          + '>|' + HORIZON.TEXT1 + '|<'
                                          + HORIZON.CODE_DESCRIPTION + '|' AS VARCHAR(4000))
                                     WHEN HORIZON.CodeRowCounter = 1
                                          AND HORIZON.RowCounter <> 1
                                          AND HORIZON.CODE_GROUP = 'GTo Policy'
                                     THEN CAST (CTE_HORIZON_CONCATENATED.TEXT1
                                          + '|' + HORIZON.CODE_DESCRIPTION
                                          + '>|' + HORIZON.TEXT1 AS VARCHAR(4000))
                                     WHEN HORIZON.CodeRowCounter = HORIZON.MaxCodeRowCounter
                                          AND HORIZON.CODE_GROUP = 'GTo Policy'
                                     THEN CAST (CTE_HORIZON_CONCATENATED.TEXT1
                                          + ' ' + RTRIM(HORIZON.TEXT1)
                                          + '|<' + HORIZON.CODE_DESCRIPTION
                                          + '|' AS VARCHAR(4000))
                                     WHEN HORIZON.GroupRowCounter = 1
                                          AND HORIZON.RowCounter <> 1
                                          AND HORIZON.GroupRowCounter = HORIZON.MaxGroupRowCounter
                                          AND HORIZON.CODE_GROUP = 'GTo Groups'
                                     THEN CAST (CTE_HORIZON_CONCATENATED.TEXT1
                                          + '|' + HORIZON.CODE_DESCRIPTION
                                          + RTRIM(CAST(CTE_HORIZON_CONCATENATED.GroupCounter AS CHAR(2)))
                                          + '>|' + HORIZON.TEXT1 + '|<'
                                          + HORIZON.CODE_DESCRIPTION
                                          + RTRIM(CAST(CTE_HORIZON_CONCATENATED.GroupCounter AS CHAR(2)))
                                          + '|' AS VARCHAR(4000))
                                     WHEN HORIZON.GroupRowCounter = 1
                                          AND HORIZON.RowCounter <> 1
                                          AND HORIZON.CODE_GROUP = 'GTo Groups'
                                     THEN CAST (CTE_HORIZON_CONCATENATED.TEXT1
                                          + '|' + HORIZON.CODE_DESCRIPTION
                                          + RTRIM(CAST(CTE_HORIZON_CONCATENATED.GroupCounter AS CHAR(2)))
                                          + '>|' + HORIZON.TEXT1 AS VARCHAR(4000))
                                     WHEN HORIZON.GroupRowCounter = HORIZON.MaxGroupRowCounter
                                          AND HORIZON.CODE_GROUP = 'GTo Groups'
                                     THEN CAST (CTE_HORIZON_CONCATENATED.TEXT1
                                          + ' ' + RTRIM(HORIZON.TEXT1) + '|<'
                                          + HORIZON.CODE_DESCRIPTION
                                          + RTRIM(CAST(CTE_HORIZON_CONCATENATED.GroupCounter AS CHAR(2)))
                                          + '|' AS VARCHAR(4000))
                                     ELSE CAST (CTE_HORIZON_CONCATENATED.TEXT1
                                          + ' ' + HORIZON.TEXT1 AS VARCHAR(4000))
                                END TEXT1
                       FROM     #HORIZON_TEMP HORIZON
                                JOIN CTE_HORIZON_CONCATENATED ON HORIZON.Master_Reference = CTE_HORIZON_CONCATENATED.Master_Reference
                                                              AND HORIZON.CODE1 = CTE_HORIZON_CONCATENATED.CODE1
                                                              AND HORIZON.CODE_GROUP = CTE_HORIZON_CONCATENATED.CODE_GROUP
                                                              AND HORIZON.RowCounter = CTE_HORIZON_CONCATENATED.RowCounter
                                                              + 1
                     )
            INSERT  INTO dbo.LOOKUP_POLICY_NOTES
                    ( PolicyNumber ,
                      Code ,
                      Code_Group ,
                      [Description] ,
                      CreatedDate ,
                      AmendedDate ,
                      Note
                    )
                    SELECT  Master_Reference ,
                            CODE1 ,
                            CAST(REPLACE(REPLACE(CODE_GROUP, 'G', 'Group '),
                                         'XXX', 'Single Entry') AS VARCHAR(20)) CODE_GROUP ,
                            CAST(CODE_DESCRIPTION AS VARCHAR(50)) ,
                            NULL ,
                            NULL ,
                            TEXT1
                    FROM    CTE_HORIZON_CONCATENATED
                    WHERE   1 = 1  --and master_reference='C026384/001'
                            AND RowCounter = MaxRowCounter -- last row per code with groups and rows concatenated
		/*End Change - 10/25/2016 Add Genius Policy Notes*/
		OPTION  ( MAXRECURSION 500 );

		/***************** delete and re-insert Insert Contract Certainty records *****************/
							  SELECT  @ContractCertainty_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )    ;		

			IF OBJECT_ID(N'tempdb..##PolicyContractCertaintyCodesTemp', N'U') IS NOT NULL
            DROP TABLE ##PolicyContractCertaintyCodesTemp;
			DELETE FROM dbo.LOOKUP_POLICY_NOTES
					WHERE CODE_Group ='|ContractCertainty|';
			
        WITH    ContractCertaintyDescCte
                  AS ( SELECT   SUBSTRING(NRNRNR, 1, 4) AS ContractCertaintyCode ,
                                ROW_NUMBER() OVER ( PARTITION BY SUBSTRING(NRNRNR,
                                                              1, 4) ORDER BY SUBSTRING(NRNRNR,
                                                              1, 4), NRNRSQ ) CodeRowCounter ,
                                COUNT(*) OVER ( PARTITION BY SUBSTRING(NRNRNR,
                                                              1, 4) ) MaxCodeRowCounter ,
                                SUBSTRING(NRNRNR, 6, 69) AS ContractCertaintyDesc
                       FROM     [SRC_GENIUS_DB].[dbo].[ZUMQDF00]
                                JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine NRR ON NRNRGU = MQNRGU
                       WHERE    MQEDDC = 'CONCRT'
                     ),
                ContractCertaintyDescConcatSourceCte
                  AS ( SELECT   ContractCertaintyDescCte.ContractCertaintyCode ,
                                ContractCertaintyDescCte.CodeRowCounter ,
                                ContractCertaintyDescCte.MaxCodeRowCounter ,
                                CAST(ContractCertaintyDescCte.ContractCertaintyDesc AS VARCHAR(4000)) ContractCertaintyDesc
                       FROM     ContractCertaintyDescCte
                       WHERE    CodeRowCounter = 1
                       UNION ALL
                       SELECT   ContractCertaintyDescCte.ContractCertaintyCode ,
                                ContractCertaintyDescCte.CodeRowCounter ,
                                ContractCertaintyDescCte.MaxCodeRowCounter ,
                                CAST(RTRIM(ContractCertaintyDescConcatSourceCte.ContractCertaintyDesc)
                                + ' '
                                + LTRIM(ContractCertaintyDescCte.ContractCertaintyDesc) AS VARCHAR(4000))
                       FROM     ContractCertaintyDescCte
                                JOIN ContractCertaintyDescConcatSourceCte ON ContractCertaintyDescCte.ContractCertaintyCode = ContractCertaintyDescConcatSourceCte.ContractCertaintyCode
                                                              AND ContractCertaintyDescConcatSourceCte.CodeRowCounter
                                                              + 1 = ContractCertaintyDescCte.CodeRowCounter
                     )

					 INSERT  INTO dbo.LOOKUP_POLICY_NOTES
                    ( PolicyNumber ,
                      Code ,
                      Code_Group ,
                      [Description] ,
                      CreatedDate ,
                      AmendedDate ,
                      Note
                    )
            SELECT    '|ContractCertainty|',
			ContractCertaintyCode,
			'|ContractCertainty|',
			'Description for Code',
			@ContractCertainty_data_datetime,
			@ContractCertainty_data_datetime, 
			RTRIM(ContractCertaintyDesc)
			FROM     ContractCertaintyDescConcatSourceCte
            WHERE    CodeRowCounter = MaxCodeRowCounter
			UNION ALL
			SELECT    '|ContractCertainty|',
			'-9999',
			'|ContractCertainty|',
			'Description for Code',
			@ContractCertainty_data_datetime,
			@ContractCertainty_data_datetime, 
			'Uncoded'
			OPTION  ( MAXRECURSION 500 )
					   ;
  WITH  CONTRACT_CERTAINTY_SOURCE
                  AS ( SELECT   mst.MAPORF AS Master_Reference ,
                                nrr.NRNRSQ NARRATIVE_LINE_SEQ ,
                                LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 1, 4))) AS NARR_CODE ,
                                LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 6, 3))) AS NARR_ANS
                       FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
                                INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                                AS Company ON mst.MAPNSN = Company.NCNACD
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section
                                AS sec ON mst.MAMANU = sec.SKMANU
                                          AND mst.MAMASE = sec.SKMASE
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                                AS secd ON sec.SKMANU = secd.SFMANU
                                           AND sec.SKMASE = secd.SFMASE
                                           AND sec.SKRKRS = secd.SFRKRS
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                AS cov ON secd.SFMANU = cov.COMANU
                                          AND secd.SFMASE = cov.COMASE
                                          AND secd.SFRKRS = cov.CORKRS
                                          AND secd.SFSDSQ = cov.COSDSQ
										  AND SFSDSQ='001'
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 AS ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 AS ext ON ced.M0EDSG = ext.MYEDSG
                                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine
                                AS nrr ON cov.COCVNG = nrr.NRNRGU
                       WHERE    1 = 1
                                AND cov.COCTCO = 'CCRT'
							
                     ),
                PolicyContractCertaintyCodesCte
                  AS ( SELECT   Master_Reference ,
                                NARR_CODE AS ContractCertaintyCode ,
								CAST(NARR_ANS AS CHAR(3)) ContractCertaintyNarrativeAnswer,
                                ROW_NUMBER() OVER ( PARTITION BY Master_Reference ORDER BY NARR_CODE ) ContractCertaintyRowCounter ,
                                COUNT(*) OVER ( PARTITION BY Master_Reference ) MaxContractCertaintyRowCounter
                       FROM     CONTRACT_CERTAINTY_SOURCE
                     )
					 
					SELECT  Master_Reference ,
					        ContractCertaintyCode ,
							ContractCertaintyNarrativeAnswer,
					        ContractCertaintyRowCounter ,
					        MaxContractCertaintyRowCounter 
							INTO ##PolicyContractCertaintyCodesTemp 
							FROM PolicyContractCertaintyCodesCte;
					
					 
   With             PolicyContractCertaintyCodesConcatCte
                  AS ( SELECT   Master_reference ,
                                ContractCertaintyRowCounter ,
                                MaxContractCertaintyRowCounter ,
                                CAST ( '|'+ContractCertaintyCode+'>|' +' ' + ContractCertaintyNarrativeAnswer +'|<'+ContractCertaintyCode+'|' AS VARCHAR(4000)) AS ContractCertaintyDesc
                       FROM     ##PolicyContractCertaintyCodesTemp AS PolicyContractCertaintyCodesCte
                       WHERE    PolicyContractCertaintyCodesCte.ContractCertaintyRowCounter = 1
                       UNION ALL
                       SELECT   PolicyContractCertaintyCodesCte.Master_reference ,
                                PolicyContractCertaintyCodesCte.ContractCertaintyRowCounter ,
                                PolicyContractCertaintyCodesCte.MaxContractCertaintyRowCounter ,
                                CAST(RTRIM(PolicyContractCertaintyCodesConcatCte.ContractCertaintyDesc)
                                 + '|'+PolicyContractCertaintyCodesCte.ContractCertaintyCode+'>|' 
								 +' ' + PolicyContractCertaintyCodesCte.ContractCertaintyNarrativeAnswer +'|<'+PolicyContractCertaintyCodesCte.ContractCertaintyCode+'|' AS VARCHAR(4000))
                       FROM     ##PolicyContractCertaintyCodesTemp AS PolicyContractCertaintyCodesCte
                                JOIN PolicyContractCertaintyCodesConcatCte ON PolicyContractCertaintyCodesConcatCte.Master_reference = PolicyContractCertaintyCodesCte.Master_reference
                                                              AND PolicyContractCertaintyCodesConcatCte.ContractCertaintyRowCounter
                                                              + 1 = PolicyContractCertaintyCodesCte.ContractCertaintyRowCounter
                     )




					  INSERT  INTO dbo.LOOKUP_POLICY_NOTES
                    ( PolicyNumber ,
                      Code ,
                      Code_Group ,
                      [Description] ,
                      CreatedDate ,
                      AmendedDate ,
                      Note
                    )
            SELECT    Master_Reference,
			'|CCERTAINTY|',
			'|ContractCertainty|',
			'All codes Delineated',
			@ContractCertainty_data_datetime,
			@ContractCertainty_data_datetime, 
			ContractCertaintyDesc
            FROM    PolicyContractCertaintyCodesConcatCte
            WHERE   ContractCertaintyRowCounter = MaxContractCertaintyRowCounter
			OPTION  ( MAXRECURSION 500 )


--Code for adding referee premium data

;WITH loadsgreferee
AS 
(
		SELECT DISTINCT policy + '_' + CAST(IIF(rencnt=0,'',rencnt) AS VARCHAR(50)) policy, '|ALL|' AS CODE, 'Group To Policy' AS CODE_GROUP,
		 'Top EML Block Description' AS DESCRIPTION,NULL  CreatedDate ,NULL AmendedDate ,'|Referee>|'+ referee+'|<Referee|' AS  referee
		,ROW_NUMBER()  OVER(PARTITION BY policy ORDER BY  endcnt  desc) AS latestpolicy
				FROM AW_SRC.premium_singapore.uwm100
			WHERE ISNULL(deleted_flag,0) = 0 
			AND trndat >= '2015-04-01'
			AND releas = 1
			AND ( ISNULL(referee,'N/A') <> 'N/A' 
								  )
)
INSERT  INTO dbo.LOOKUP_POLICY_NOTES
( PolicyNumber ,
Code ,
Code_Group ,
[Description] ,
CreatedDate ,
AmendedDate ,
Note
)
SELECT policy,CODE,CODE_GROUP,DESCRIPTION,CreatedDate,AmendedDate,referee
FROM loadsgreferee
WHERE latestpolicy = 1

;WITH loadhkreferee
AS 
(		 
		SELECT DISTINCT policy + '_' + CAST(IIF(rencnt=0,'',rencnt) AS VARCHAR(50)) policy, '|ALL|' AS CODE, 'Group To Policy' AS CODE_GROUP, 
		'Top EML Block Description' AS DESCRIPTION,NULL CreatedDate,NULL AmendedDate,'|Referee>|'+ referee+'|<Referee|' AS  referee
		,ROW_NUMBER()  OVER(PARTITION BY policy ORDER BY  endcnt  desc) AS latestpolicy
				FROM AW_SRC.premium_hongkong.uwm100_delta
			WHERE ISNULL(archived,0) = 0 
			AND trndat >= '2015-04-01'
			AND releas = 1
			AND ( ISNULL(referee,'N/A') <> 'N/A' 
								  )
			AND tranty <> 'Z'
)
INSERT  INTO dbo.LOOKUP_POLICY_NOTES
( PolicyNumber ,
Code ,
Code_Group ,
[Description] ,
CreatedDate ,
AmendedDate ,
Note
)
SELECT policy,CODE,CODE_GROUP,DESCRIPTION,CreatedDate,AmendedDate,referee
FROM loadhkreferee
WHERE latestpolicy = 1





		/***************** End Contract Certainty Block *****************/

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


