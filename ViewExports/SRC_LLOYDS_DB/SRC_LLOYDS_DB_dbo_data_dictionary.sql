
CREATE VIEW dbo.data_dictionary
AS 
	/**********************************************************************************
	**		Name:	dbo.data_dictionary
	**		Desc:	Builds all items needed for the Allied World data dictionary
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/19/2011		Jeff Devine		Initial version
	**		08/23/2012		Jeff Devine		Updated to match new properties
	**		
	**********************************************************************************/

	-- The following pulls extended properties and meta data to build a data dictionary
	SELECT
		ex_subject.value AS subject_area,
		ex_subject_detail.value as subject_area_detail,
		ex_bizname.value AS business_name,
		'OpenBox' AS source_system,
		t.name AS table_name,
		c.name AS column_name,
		tp.name AS column_type,
		c.max_length AS column_length,
		c.scale,
		c.is_nullable,
		c.is_identity,
		ex_bizrule.value AS business_rules,
		ex_validation.value AS validation_rules
	FROM
		sys.tables t
	INNER JOIN
		sys.all_columns c
			ON t.object_id = c.object_id
	INNER JOIN 
		sys.types tp
			ON tp.user_type_id = c.user_type_id
	LEFT JOIN
		sys.extended_properties ex_bizname -- Defines the Business Name of the column
			ON ex_bizname.major_id = c.object_id
			AND ex_bizname.minor_id = c.column_id
			AND ex_bizname.name = 'AW_BusinessName'
	LEFT JOIN
		sys.extended_properties ex_bizrule -- Define and Business Rules for the column
			ON ex_bizrule.major_id = c.object_id
			AND ex_bizrule.minor_id = c.column_id
			AND ex_bizrule.name = 'AW_BusinessRules' 
	LEFT JOIN
		sys.extended_properties ex_subject -- Defines the Subject Area of the column
			ON ex_subject.major_id = c.object_id
			AND ex_subject.minor_id = c.column_id
			AND ex_subject.name = 'AW_SubjectArea'
	LEFT JOIN
		sys.extended_properties ex_subject_detail -- Defines the Sub set of data Subject Area
			ON ex_subject_detail.major_id = c.object_id
			AND ex_subject_detail.minor_id = c.column_id
			AND ex_subject_detail.name = 'AW_SubjecAreaDetail'
	LEFT JOIN
		sys.extended_properties ex_validation -- Defines any Validation Rules for the column
			ON ex_validation.major_id = c.object_id
			AND ex_validation.minor_id = c.column_id
			AND ex_validation.name = 'AW_ValidationRules'
			
			

