
CREATE VIEW tirs_insight.[stage_transaction_type]
AS
    /**********************************************************************************
    *
	*		Name:	tirs_insight.stage_transaction_type
	*		Desc:	A view of  TIRS transaction types
	*
	*		Date:			Author:			Description:
	*		----------		-----------		--------------------------------------
	*		07/03/2012		Jeff Devine     Initial version
	*
	*		
	**********************************************************************************/

    SELECT
        ISNULL(transaction_type_mapping_key, row_number() OVER ( ORDER BY row_key )) AS transaction_type_mapping_key,
        external_key ,
        external_group ,
        transaction_type_code ,
        transaction_type_name ,
        transaction_type_group ,
        source_key ,
        SUBSTRING(master.dbo.fn_varbintohexstr(
            HashBytes('SHA1', external_group 
                            + transaction_type_code
                            + transaction_type_name
                            + transaction_type_group )
        ), 3, 32) AS hash_value
    FROM (
        SELECT
            t.transaction_type_mapping_key,
            s.source_key,
            'Claims' as external_group,
            c.trans_cd as external_key,
            c.trans_cd as row_key,
            CAST(c.trans_cd as VARCHAR(10)) as transaction_type_code,
            c.desc_txt as transaction_type_name,
            CASE c.pymt_flg 
                WHEN 'Y' THEN 'Payment'
                ELSE 'Non-Payment'
            END AS transaction_type_group
        FROM 
            AW_SRC.tirs_insight.xrf_trans_cds c 
        CROSS JOIN
            INSIGHT.dbo.sources s
        LEFT JOIN
			INSIGHT.mapping.transaction_types t
                ON t.external_key = c.trans_cd
                AND t.source_key = s.source_key
        WHERE
            s.source_name = 'TIRS'
    ) source_data
    


