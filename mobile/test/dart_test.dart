// Simple Dart test without Flutter dependencies
void main() {
  print('Running simple Dart test...');
  
  // Basic assertions
  assert(1 + 1 == 2, 'Basic math should work');
  assert('hello' == 'hello', 'String comparison should work');
  
  // List operations
  final list = [1, 2, 3];
  assert(list.length == 3, 'List length should be correct');
  assert(list.first == 1, 'First element should be correct');
  
  print('✅ All Dart tests passed!');
}
