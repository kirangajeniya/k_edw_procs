
CREATE VIEW openbox_insight.stage_applicable_treaty
AS
    SELECT  at.lApplicableTreatyKey as applicable_treaty_key,
			at.sTreatyCode as treaty_code,
			at.sTreaty as treaty,
			at.sTreatySearch as treaty_search,
			d.department_mapping_key,
			p.product_mapping_key,
			s.source_key,
			SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
				( ISNULL(CAST(at.sTreatyCode AS VARCHAR(10)),
				'NULL')				
				+ ISNULL(CAST(at.sTreaty AS VARCHAR(50)),
				'NULL')
				+ ISNULL(CAST(at.sTreatySearch AS VARCHAR(50)),
				'NULL')
				+ ISNULL(CAST(d.department_mapping_key AS VARCHAR(10)),
				'NULL')
				+ ISNULL(CAST(p.product_mapping_key AS VARCHAR(10)),
				'NULL') ))), 3,
				32) AS hash_value
	FROM AW_SRC.openbox_insight.ApplicableTreaty at
    INNER JOIN Insight.mapping.departments d
		ON at.lDepartmentKey = d.department_key
	INNER JOIN Insight.mapping.products p
		ON at.lProductKey = p.product_key
	CROSS JOIN INSIGHT..sources s
	WHERE s.source_name = 'OPENBOX'


