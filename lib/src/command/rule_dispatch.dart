import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

final class RuleDispatch extends RecursiveAstVisitor<void> implements RuleVisitorRegistry {
  final _visitors = <Type, List<AstVisitor<Object?>>>{};
  final _afterLibrary = <void Function()>[];

  // Any node kind without an override here must fail the run, not be skipped.
  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('unsupported registration: ${invocation.memberName}');

  @override
  void afterLibrary(AbstractAnalysisRule rule, void Function() callback) =>
      _afterLibrary.add(callback);

  void finishLibrary() {
    for (final callback in _afterLibrary) {
      callback();
    }
  }

  void _add(Type kind, AstVisitor<Object?> visitor) => (_visitors[kind] ??= []).add(visitor);

  void _run(Type kind, AstNode node) {
    for (final visitor in _visitors[kind] ?? const <AstVisitor<Object?>>[]) {
      node.accept(visitor);
    }
  }

  @override
  void addAdjacentStrings(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(AdjacentStrings, visitor);

  @override
  void addAnnotation(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(Annotation, visitor);

  @override
  void addArgumentList(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ArgumentList, visitor);

  @override
  void addAsExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(AsExpression, visitor);

  @override
  void addAssertStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(AssertStatement, visitor);

  @override
  void addAssignmentExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(AssignmentExpression, visitor);

  @override
  void addBinaryExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(BinaryExpression, visitor);

  @override
  void addBlock(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) => _add(Block, visitor);

  @override
  void addCascadeExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(CascadeExpression, visitor);

  @override
  void addClassDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ClassDeclaration, visitor);

  @override
  void addCompilationUnit(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(CompilationUnit, visitor);

  @override
  void addConditionalExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ConditionalExpression, visitor);

  @override
  void addConstructorDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ConstructorDeclaration, visitor);

  @override
  void addContinueStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ContinueStatement, visitor);

  @override
  void addDeclaredIdentifier(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(DeclaredIdentifier, visitor);

  @override
  void addDeclaredVariablePattern(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(DeclaredVariablePattern, visitor);

  @override
  void addDoStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(DoStatement, visitor);

  @override
  void addDotShorthandConstructorInvocation(
    AbstractAnalysisRule rule,
    AstVisitor<Object?> visitor,
  ) => _add(DotShorthandConstructorInvocation, visitor);

  @override
  void addDotShorthandInvocation(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(DotShorthandInvocation, visitor);

  @override
  void addDotShorthandPropertyAccess(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(DotShorthandPropertyAccess, visitor);

  @override
  void addDoubleLiteral(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(DoubleLiteral, visitor);

  @override
  void addExportDirective(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ExportDirective, visitor);

  @override
  void addExpressionStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ExpressionStatement, visitor);

  @override
  void addExtensionDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ExtensionDeclaration, visitor);

  @override
  void addExtensionTypeDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ExtensionTypeDeclaration, visitor);

  @override
  void addFieldDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(FieldDeclaration, visitor);

  @override
  void addForEachPartsWithPattern(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ForEachPartsWithPattern, visitor);

  @override
  void addForStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ForStatement, visitor);

  @override
  void addFormalParameterList(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(FormalParameterList, visitor);

  @override
  void addFunctionDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(FunctionDeclaration, visitor);

  @override
  void addFunctionDeclarationStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(FunctionDeclarationStatement, visitor);

  @override
  void addFunctionExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(FunctionExpression, visitor);

  @override
  void addFunctionExpressionInvocation(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(FunctionExpressionInvocation, visitor);

  @override
  void addGenericFunctionType(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(GenericFunctionType, visitor);

  @override
  void addIfElement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(IfElement, visitor);

  @override
  void addIfStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(IfStatement, visitor);

  @override
  void addImportDirective(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ImportDirective, visitor);

  @override
  void addIndexExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(IndexExpression, visitor);

  @override
  void addInstanceCreationExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(InstanceCreationExpression, visitor);

  @override
  void addIntegerLiteral(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(IntegerLiteral, visitor);

  @override
  void addInterpolationExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(InterpolationExpression, visitor);

  @override
  void addIsExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(IsExpression, visitor);

  @override
  void addLabeledStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(LabeledStatement, visitor);

  @override
  void addListLiteral(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ListLiteral, visitor);

  @override
  void addLogicalOrPattern(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(LogicalOrPattern, visitor);

  @override
  void addMethodDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(MethodDeclaration, visitor);

  @override
  void addMethodInvocation(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(MethodInvocation, visitor);

  @override
  void addMixinDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(MixinDeclaration, visitor);

  @override
  void addNullCheckPattern(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(NullCheckPattern, visitor);

  @override
  void addNamedArgument(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(NamedArgument, visitor);

  @override
  void addNamedType(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(NamedType, visitor);

  @override
  void addObjectPattern(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ObjectPattern, visitor);

  @override
  void addParenthesizedExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ParenthesizedExpression, visitor);

  @override
  void addPartDirective(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(PartDirective, visitor);

  @override
  void addPatternVariableDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(PatternVariableDeclaration, visitor);

  @override
  void addPostfixExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(PostfixExpression, visitor);

  @override
  void addPrefixedIdentifier(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(PrefixedIdentifier, visitor);

  @override
  void addPropertyAccess(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(PropertyAccess, visitor);

  @override
  void addRecordLiteral(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(RecordLiteral, visitor);

  @override
  void addRecordPattern(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(RecordPattern, visitor);

  @override
  void addRecordTypeAnnotation(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(RecordTypeAnnotation, visitor);

  @override
  void addReturnStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ReturnStatement, visitor);

  @override
  void addSetOrMapLiteral(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(SetOrMapLiteral, visitor);

  @override
  void addSimpleIdentifier(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(SimpleIdentifier, visitor);

  @override
  void addSimpleStringLiteral(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(SimpleStringLiteral, visitor);

  @override
  void addSpreadElement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(SpreadElement, visitor);

  @override
  void addStringInterpolation(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(StringInterpolation, visitor);

  @override
  void addSwitchExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(SwitchExpression, visitor);

  @override
  void addSwitchStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(SwitchStatement, visitor);

  @override
  void addThrowExpression(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(ThrowExpression, visitor);

  @override
  void addTopLevelVariableDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(TopLevelVariableDeclaration, visitor);

  @override
  void addTryStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(TryStatement, visitor);

  @override
  void addVariableDeclaration(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(VariableDeclaration, visitor);

  @override
  void addVariableDeclarationList(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(VariableDeclarationList, visitor);

  @override
  void addWhenClause(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(WhenClause, visitor);

  @override
  void addWhileStatement(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(WhileStatement, visitor);

  @override
  void addWildcardPattern(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(WildcardPattern, visitor);

  @override
  void addWithClause(AbstractAnalysisRule rule, AstVisitor<Object?> visitor) =>
      _add(WithClause, visitor);

  @override
  void visitAdjacentStrings(AdjacentStrings node) {
    _run(AdjacentStrings, node);
    super.visitAdjacentStrings(node);
  }

  @override
  void visitAnnotation(Annotation node) {
    _run(Annotation, node);
    super.visitAnnotation(node);
  }

  @override
  void visitArgumentList(ArgumentList node) {
    _run(ArgumentList, node);
    super.visitArgumentList(node);
  }

  @override
  void visitAsExpression(AsExpression node) {
    _run(AsExpression, node);
    super.visitAsExpression(node);
  }

  @override
  void visitAssertStatement(AssertStatement node) {
    _run(AssertStatement, node);
    super.visitAssertStatement(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _run(AssignmentExpression, node);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    _run(BinaryExpression, node);
    super.visitBinaryExpression(node);
  }

  @override
  void visitBlock(Block node) {
    _run(Block, node);
    super.visitBlock(node);
  }

  @override
  void visitCascadeExpression(CascadeExpression node) {
    _run(CascadeExpression, node);
    super.visitCascadeExpression(node);
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    _run(ClassDeclaration, node);
    super.visitClassDeclaration(node);
  }

  @override
  void visitCompilationUnit(CompilationUnit node) {
    _run(CompilationUnit, node);
    super.visitCompilationUnit(node);
  }

  @override
  void visitConditionalExpression(ConditionalExpression node) {
    _run(ConditionalExpression, node);
    super.visitConditionalExpression(node);
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    _run(ConstructorDeclaration, node);
    super.visitConstructorDeclaration(node);
  }

  @override
  void visitContinueStatement(ContinueStatement node) {
    _run(ContinueStatement, node);
    super.visitContinueStatement(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    _run(DeclaredIdentifier, node);
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    _run(DeclaredVariablePattern, node);
    super.visitDeclaredVariablePattern(node);
  }

  @override
  void visitDoStatement(DoStatement node) {
    _run(DoStatement, node);
    super.visitDoStatement(node);
  }

  @override
  void visitDotShorthandConstructorInvocation(DotShorthandConstructorInvocation node) {
    _run(DotShorthandConstructorInvocation, node);
    super.visitDotShorthandConstructorInvocation(node);
  }

  @override
  void visitDotShorthandInvocation(DotShorthandInvocation node) {
    _run(DotShorthandInvocation, node);
    super.visitDotShorthandInvocation(node);
  }

  @override
  void visitDotShorthandPropertyAccess(DotShorthandPropertyAccess node) {
    _run(DotShorthandPropertyAccess, node);
    super.visitDotShorthandPropertyAccess(node);
  }

  @override
  void visitDoubleLiteral(DoubleLiteral node) {
    _run(DoubleLiteral, node);
    super.visitDoubleLiteral(node);
  }

  @override
  void visitExportDirective(ExportDirective node) {
    _run(ExportDirective, node);
    super.visitExportDirective(node);
  }

  @override
  void visitExpressionStatement(ExpressionStatement node) {
    _run(ExpressionStatement, node);
    super.visitExpressionStatement(node);
  }

  @override
  void visitExtensionDeclaration(ExtensionDeclaration node) {
    _run(ExtensionDeclaration, node);
    super.visitExtensionDeclaration(node);
  }

  @override
  void visitExtensionTypeDeclaration(ExtensionTypeDeclaration node) {
    _run(ExtensionTypeDeclaration, node);
    super.visitExtensionTypeDeclaration(node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    _run(FieldDeclaration, node);
    super.visitFieldDeclaration(node);
  }

  @override
  void visitForEachPartsWithPattern(ForEachPartsWithPattern node) {
    _run(ForEachPartsWithPattern, node);
    super.visitForEachPartsWithPattern(node);
  }

  @override
  void visitForStatement(ForStatement node) {
    _run(ForStatement, node);
    super.visitForStatement(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    _run(FormalParameterList, node);
    super.visitFormalParameterList(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    _run(FunctionDeclaration, node);
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    _run(FunctionDeclarationStatement, node);
    super.visitFunctionDeclarationStatement(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    _run(FunctionExpression, node);
    super.visitFunctionExpression(node);
  }

  @override
  void visitFunctionExpressionInvocation(FunctionExpressionInvocation node) {
    _run(FunctionExpressionInvocation, node);
    super.visitFunctionExpressionInvocation(node);
  }

  @override
  void visitGenericFunctionType(GenericFunctionType node) {
    _run(GenericFunctionType, node);
    super.visitGenericFunctionType(node);
  }

  @override
  void visitIfElement(IfElement node) {
    _run(IfElement, node);
    super.visitIfElement(node);
  }

  @override
  void visitIfStatement(IfStatement node) {
    _run(IfStatement, node);
    super.visitIfStatement(node);
  }

  @override
  void visitImportDirective(ImportDirective node) {
    _run(ImportDirective, node);
    super.visitImportDirective(node);
  }

  @override
  void visitIndexExpression(IndexExpression node) {
    _run(IndexExpression, node);
    super.visitIndexExpression(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _run(InstanceCreationExpression, node);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitIntegerLiteral(IntegerLiteral node) {
    _run(IntegerLiteral, node);
    super.visitIntegerLiteral(node);
  }

  @override
  void visitInterpolationExpression(InterpolationExpression node) {
    _run(InterpolationExpression, node);
    super.visitInterpolationExpression(node);
  }

  @override
  void visitIsExpression(IsExpression node) {
    _run(IsExpression, node);
    super.visitIsExpression(node);
  }

  @override
  void visitLabeledStatement(LabeledStatement node) {
    _run(LabeledStatement, node);
    super.visitLabeledStatement(node);
  }

  @override
  void visitListLiteral(ListLiteral node) {
    _run(ListLiteral, node);
    super.visitListLiteral(node);
  }

  @override
  void visitLogicalOrPattern(LogicalOrPattern node) {
    _run(LogicalOrPattern, node);
    super.visitLogicalOrPattern(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    _run(MethodDeclaration, node);
    super.visitMethodDeclaration(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _run(MethodInvocation, node);
    super.visitMethodInvocation(node);
  }

  @override
  void visitMixinDeclaration(MixinDeclaration node) {
    _run(MixinDeclaration, node);
    super.visitMixinDeclaration(node);
  }

  @override
  void visitNullCheckPattern(NullCheckPattern node) {
    _run(NullCheckPattern, node);
    super.visitNullCheckPattern(node);
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    _run(NamedArgument, node);
    super.visitNamedArgument(node);
  }

  @override
  void visitNamedType(NamedType node) {
    _run(NamedType, node);
    super.visitNamedType(node);
  }

  @override
  void visitObjectPattern(ObjectPattern node) {
    _run(ObjectPattern, node);
    super.visitObjectPattern(node);
  }

  @override
  void visitParenthesizedExpression(ParenthesizedExpression node) {
    _run(ParenthesizedExpression, node);
    super.visitParenthesizedExpression(node);
  }

  @override
  void visitPartDirective(PartDirective node) {
    _run(PartDirective, node);
    super.visitPartDirective(node);
  }

  @override
  void visitPatternVariableDeclaration(PatternVariableDeclaration node) {
    _run(PatternVariableDeclaration, node);
    super.visitPatternVariableDeclaration(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    _run(PostfixExpression, node);
    super.visitPostfixExpression(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _run(PrefixedIdentifier, node);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _run(PropertyAccess, node);
    super.visitPropertyAccess(node);
  }

  @override
  void visitRecordLiteral(RecordLiteral node) {
    _run(RecordLiteral, node);
    super.visitRecordLiteral(node);
  }

  @override
  void visitRecordPattern(RecordPattern node) {
    _run(RecordPattern, node);
    super.visitRecordPattern(node);
  }

  @override
  void visitRecordTypeAnnotation(RecordTypeAnnotation node) {
    _run(RecordTypeAnnotation, node);
    super.visitRecordTypeAnnotation(node);
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    _run(ReturnStatement, node);
    super.visitReturnStatement(node);
  }

  @override
  void visitSetOrMapLiteral(SetOrMapLiteral node) {
    _run(SetOrMapLiteral, node);
    super.visitSetOrMapLiteral(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    _run(SimpleIdentifier, node);
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    _run(SimpleStringLiteral, node);
    super.visitSimpleStringLiteral(node);
  }

  @override
  void visitSpreadElement(SpreadElement node) {
    _run(SpreadElement, node);
    super.visitSpreadElement(node);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    _run(StringInterpolation, node);
    super.visitStringInterpolation(node);
  }

  @override
  void visitSwitchExpression(SwitchExpression node) {
    _run(SwitchExpression, node);
    super.visitSwitchExpression(node);
  }

  @override
  void visitSwitchStatement(SwitchStatement node) {
    _run(SwitchStatement, node);
    super.visitSwitchStatement(node);
  }

  @override
  void visitThrowExpression(ThrowExpression node) {
    _run(ThrowExpression, node);
    super.visitThrowExpression(node);
  }

  @override
  void visitTopLevelVariableDeclaration(TopLevelVariableDeclaration node) {
    _run(TopLevelVariableDeclaration, node);
    super.visitTopLevelVariableDeclaration(node);
  }

  @override
  void visitTryStatement(TryStatement node) {
    _run(TryStatement, node);
    super.visitTryStatement(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    _run(VariableDeclaration, node);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitVariableDeclarationList(VariableDeclarationList node) {
    _run(VariableDeclarationList, node);
    super.visitVariableDeclarationList(node);
  }

  @override
  void visitWhenClause(WhenClause node) {
    _run(WhenClause, node);
    super.visitWhenClause(node);
  }

  @override
  void visitWhileStatement(WhileStatement node) {
    _run(WhileStatement, node);
    super.visitWhileStatement(node);
  }

  @override
  void visitWildcardPattern(WildcardPattern node) {
    _run(WildcardPattern, node);
    super.visitWildcardPattern(node);
  }

  @override
  void visitWithClause(WithClause node) {
    _run(WithClause, node);
    super.visitWithClause(node);
  }
}
