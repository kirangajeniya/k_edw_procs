
CREATE VIEW openbox_insight.[stage_transaction_type]
AS
    /**********************************************************************************
    *
	*		Name:	openbox_insight.stage_transaction_types
	*		Desc:	A view of OpenBox/Lloyds transaction types
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		07/03/2012		Jeff Devine     Updated view boilerplate
	*
	*		
	**********************************************************************************/

    SELECT  ISNULL(transaction_type_mapping_key,
                   row_number() OVER ( ORDER BY row_key )) AS transaction_type_mapping_key ,
            external_group ,
            external_key ,
            transaction_type_code ,
            transaction_type_name ,
            source_key ,
            SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
                                                             ( transaction_type_code
                                                              + transaction_type_name ))),
                      3, 32) AS hash_value
    FROM    ( SELECT    tt.transaction_type_mapping_key ,
                        'Premiums' AS external_group ,
                        lTypeOfTransactionKey AS external_key ,
                        lTypeOfTransactionKey AS row_key ,
                        CAST(sCode AS VARCHAR(10)) AS transaction_type_code ,
                        CAST(sTypeOfTransaction AS VARCHAR(100)) AS transaction_type_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeOfTransaction
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.transaction_types tt ON lTypeOfTransactionKey = tt.external_key
                                                              AND tt.source_key = s.source_key
                                                              AND tt.external_group = 'premiums'
              WHERE     s.source_name = 'OPENBOX'
              UNION ALL
              SELECT    tt.transaction_type_mapping_key ,
                        'Deductions' AS external_group ,
                        lTypeOfDeductionkey AS external_key ,
                        lTypeOfDeductionkey AS row_key ,
                        CAST(sCode AS VARCHAR(10)) AS transaction_type_code ,
                        CAST(sDeduction AS VARCHAR(100)) AS transaction_type_name ,
                        s.source_key
              FROM      AW_SRC.openbox_insight.TypeofDeduction
                        CROSS JOIN INSIGHT..sources s
                        LEFT JOIN INSIGHT.mapping.transaction_types tt ON lTypeOfDeductionkey = tt.external_key
                                                              AND tt.source_key = s.source_key
                                                              AND tt.external_group = 'deductions'
              WHERE     s.source_name = 'OPENBOX'
            ) source_data  
    


